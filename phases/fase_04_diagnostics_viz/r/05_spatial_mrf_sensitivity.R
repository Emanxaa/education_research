# ==============================================================================
# Spatial Sensitivity Check (R mgcv MRF Smooth — Zero Blocked DLLs)
# Triggered by Global Moran's I decision branch:
#   - Track A M3 online_learning u_hat: I = 0.2774, p_perm = 0.0219
#   - Track B M3 online_learning u_hat: I = 0.4624, p_perm = 0.0006
#   - Track B M3 structured ICT (R812) u_hat: I = 0.0951, p_perm = 0.3196 (NS)
# Compares fixed-effect ORs from standard iid `s(kode_bps, bs="re")` vs
# spatial Markov Random Field `s(kode_bps, bs="mrf", xt=list(nb=nb_list))`.
# ==============================================================================

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(readr)
  library(jsonlite)
  library(mgcv)
})

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  f <- grep("^--file=", args, value = TRUE)
  if (length(f) > 0) dirname(normalizePath(sub("^--file=", "", f[1]), winslash = "/")) else getwd()
}

SCRIPT_DIR <- get_script_dir()
REPO_ROOT <- normalizePath(file.path(SCRIPT_DIR, "..", "..", ".."), winslash = "/")
TABLES_DIR <- file.path(REPO_ROOT, "tables")

# Build nb list for mgcv::s(..., bs="mrf")
wil <- fromJSON(file.path(REPO_ROOT, "config", "master_wilayah.json"))
codes <- sort(as.character(wil$kabupaten_kota_jabar$kode_bps))
adj <- fromJSON(file.path(REPO_ROOT, "config", "jabar_queen_adjacency.json"))$adjacency
nb_list <- lapply(codes, function(k) as.character(adj[[k]]))
names(nb_list) <- codes

con <- dbConnect(SQLite(), file.path(REPO_ROOT, "data", "master_j2_t1_digital_learning.sqlite"))
df_a <- dbGetQuery(con, "SELECT * FROM fact_secondary_students WHERE in_track_a_formal = 1")
df_b <- dbGetQuery(con, "SELECT * FROM fact_secondary_students WHERE in_track_b_formal = 1")
dbDisconnect(con)

prep_df <- function(df, is_b = FALSE) {
  out <- df %>%
    mutate(
      kode_bps = factor(as.character(kode_bps), levels = codes),
      age_c = age - 15,
      hh_size_c = hh_size - 4,
      y2021 = as.integer(tahun == 2021),
      y2022 = as.integer(tahun == 2022),
      y2023 = as.integer(tahun == 2023),
      school_tier = relevel(factor(school_tier, levels = c("Junior_Secondary", "Senior_General", "Senior_Vocational")), ref = "Junior_Secondary"),
      device_tier = relevel(factor(device_tier, levels = c("HP_Only", "None", "PC_Laptop_Tablet")), ref = "HP_Only"),
      exp_quintile_f = relevel(factor(as.integer(exp_quintile), levels = 1:5), ref = "1"),
      krt_edu_cat = relevel(factor(krt_edu_cat, levels = c("Primary_SD", "No_Primary", "Junior_SMP", "Senior_SMA_SMK", "Tertiary_Univ")), ref = "Primary_SD"),
      tipe_wilayah = relevel(factor(tipe_wilayah, levels = c("KABUPATEN", "KOTA")), ref = "KABUPATEN")
    )
  if (is_b) {
    out <- out %>% mutate(school_sector = relevel(factor(school_sector, levels = c("Negeri", "Swasta")), ref = "Negeri"))
  }
  out
}

df_a <- prep_df(df_a, FALSE)
df_b <- prep_df(df_b, TRUE)

run_pair <- function(df, outcome, rhs_base, label) {
  fml_re <- as.formula(paste0(outcome, " ~ ", rhs_base, " + s(kode_bps, bs='re')"))
  fml_mrf <- as.formula(paste0(outcome, " ~ ", rhs_base, " + s(kode_bps, bs='mrf', xt=list(nb=nb_list))"))
  m_re <- gam(fml_re, data = df, family = binomial(), weights = weind_norm_kab, method = "REML")
  m_mrf <- gam(fml_mrf, data = df, family = binomial(), weights = weind_norm_kab, method = "REML")

  st_re <- summary(m_re)$p.table
  st_mrf <- summary(m_mrf)$p.table
  keep_terms <- intersect(rownames(st_re), c(
    "device_tierPC_Laptop_Tablet", "device_tierNone", "internet_at_home",
    "exp_quintile_f5", "school_tierSenior_General", "school_tierSenior_Vocational",
    "school_sectorSwasta", "r105_urban", "tipe_wilayahKOTA", "y2023"
  ))
  rows <- lapply(keep_terms, function(trm) {
    b_re <- st_re[trm, 1]; se_re <- st_re[trm, 2]; p_re <- st_re[trm, 4]
    b_mrf <- st_mrf[trm, 1]; se_mrf <- st_mrf[trm, 2]; p_mrf <- st_mrf[trm, 4]
    tibble(
      model_label = label,
      term = trm,
      or_iid_re = round(exp(b_re), 4),
      ci_re = sprintf("[%.2f, %.2f]", exp(b_re - 1.96 * se_re), exp(b_re + 1.96 * se_re)),
      p_re = p_re,
      or_spatial_mrf = round(exp(b_mrf), 4),
      ci_mrf = sprintf("[%.2f, %.2f]", exp(b_mrf - 1.96 * se_mrf), exp(b_mrf + 1.96 * se_mrf)),
      p_mrf = p_mrf,
      rel_diff_or_pct = round((exp(b_mrf) - exp(b_re)) / exp(b_re) * 100, 2),
      aic_iid_re = round(AIC(m_re), 2),
      aic_spatial_mrf = round(AIC(m_mrf), 2),
      edf_re = round(summary(m_re)$s.table[1, "edf"], 2),
      edf_mrf = round(summary(m_mrf)$s.table[1, "edf"], 2),
      converged_mrf = isTRUE(m_mrf$converged)
    )
  })
  bind_rows(rows)
}

rhs_a <- "age_c + female + school_tier + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2021 + y2022 + y2023"
rhs_b <- "age_c + female + school_tier + school_sector + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2023"

res <- bind_rows(
  run_pair(df_a, "online_learning", rhs_a, "Track_A_M3_online_learning"),
  run_pair(df_b, "online_learning", rhs_b, "Track_B_M3_online_learning"),
  run_pair(df_b, "ict_literacy", rhs_b, "Track_B_M3_structured_ict_R812")
)

out_p <- file.path(TABLES_DIR, "r_spatial_mrf_sensitivity.csv")
write_csv(res, out_p)
cat(sprintf("Saved: %s (%d rows)\n", out_p, nrow(res)))
print(as.data.frame(res %>% select(model_label, term, or_iid_re, or_spatial_mrf, rel_diff_or_pct, aic_iid_re, aic_spatial_mrf, converged_mrf)), row.names = FALSE)
