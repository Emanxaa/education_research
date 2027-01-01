# ==============================================================================
# Statistical Integrity & Sensitivity Audit for REVISI_V1.txt (Pure R, Zero DLLs)
# Outputs in `tables/`:
#   1. r_audit_track_a_period_and_ame.csv : 2020-21 (R811_B) vs 2022-23 (R811_H) + Track A M3 AME
#   2. r_moran_weights_sensitivity.csv    : Queen vs k-NN (k=4) vs Inverse-Distance Moran's I + u_0j SEs
#   3. r_audit_r811k_stability.csv        : R811_K unweighted counts + device-user-only & 2023-only sensitivity
# ==============================================================================

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(readr)
  library(jsonlite)
  library(survey)
})

options(survey.lonely.psu = "adjust")

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  f <- grep("^--file=", args, value = TRUE)
  if (length(f) > 0) dirname(normalizePath(sub("^--file=", "", f[1]), winslash = "/")) else getwd()
}

SCRIPT_DIR <- get_script_dir()
REPO_ROOT  <- normalizePath(file.path(SCRIPT_DIR, "..", "..", ".."), winslash = "/")
TABLES_DIR <- file.path(REPO_ROOT, "tables")

# ---- Load SQLite & .env ----
con <- dbConnect(SQLite(), file.path(REPO_ROOT, "data", "master_j2_t1_digital_learning.sqlite"))
df_a_raw <- dbGetQuery(con, "SELECT * FROM fact_secondary_students WHERE in_track_a_formal = 1")
df_b_raw <- dbGetQuery(con, "SELECT * FROM fact_secondary_students WHERE in_track_b_formal = 1")
dbDisconnect(con)

prep_df <- function(df, is_b = FALSE) {
  out <- df %>%
    mutate(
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

df_a <- prep_df(df_a_raw, FALSE)
df_b <- prep_df(df_b_raw, TRUE)

# ==============================================================================
# 1. Track A Wave-Period Sensitivity (2020-2021 R811_B vs 2022-2023 R811_H) + AME
# ==============================================================================
des_a_full <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = df_a, nest = TRUE)
rhs_a_full <- ~ age_c + female + school_tier + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2021 + y2022 + y2023
fit_a_full <- svyglm(update(rhs_a_full, online_learning ~ .), design = des_a_full, family = quasibinomial())

gcomp_eval <- function(fit, rhs_fml, data_df, set_list) {
  w_n <- data_df$weind / sum(data_df$weind)
  cf <- data_df
  for (nm in names(set_list)) {
    val <- set_list[[nm]]
    cf[[nm]] <- if (is.factor(data_df[[nm]])) factor(rep(as.character(val), nrow(cf)), levels = levels(data_df[[nm]])) else val
  }
  Xc <- model.matrix(rhs_fml, data = cf)
  beta <- coef(fit)
  p <- plogis(pmax(pmin(as.numeric(Xc %*% beta), 30), -30))
  list(pr = sum(w_n * p), grad = as.numeric(colSums((w_n * p * (1 - p)) * Xc)))
}

V_a <- vcov(fit_a_full)
ame_rows <- list()
add_ame_a <- function(lbl, s1, s0) {
  e1 <- gcomp_eval(fit_a_full, rhs_a_full, df_a, s1)
  e0 <- gcomp_eval(fit_a_full, rhs_a_full, df_a, s0)
  diff <- (e1$pr - e0$pr) * 100
  gd <- e1$grad - e0$grad
  se <- sqrt(max(as.numeric(t(gd) %*% V_a %*% gd), 0)) * 100
  ame_rows[[length(ame_rows) + 1L]] <<- tibble(
    analysis = "Track_A_M3_Pooled_AME_pp", term = lbl,
    n = nrow(df_a), est = round(diff, 2), ci_low = round(diff - 1.96 * se, 2), ci_high = round(diff + 1.96 * se, 2),
    p_value = NA_real_, note = sprintf("pr1=%.2f%%, pr0=%.2f%%", e1$pr * 100, e0$pr * 100)
  )
}
add_ame_a("internet_at_home (Yes - No)", list(internet_at_home = 1), list(internet_at_home = 0))
add_ame_a("device_tier (PC_Laptop_Tablet - HP_Only)", list(device_tier = "PC_Laptop_Tablet"), list(device_tier = "HP_Only"))
add_ame_a("device_tier (None - HP_Only)", list(device_tier = "None"), list(device_tier = "HP_Only"))

# Period splits: 2020-2021 (R811_B) vs 2022-2023 (R811_H)
df_a_2021 <- df_a %>% filter(tahun %in% c(2020, 2021))
des_2021  <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = df_a_2021, nest = TRUE)
fit_2021  <- svyglm(online_learning ~ age_c + female + school_tier + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2021, design = des_2021, family = quasibinomial())

df_a_2223 <- df_a %>% filter(tahun %in% c(2022, 2023))
des_2223  <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = df_a_2223, nest = TRUE)
fit_2223  <- svyglm(online_learning ~ age_c + female + school_tier + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2023, design = des_2223, family = quasibinomial())

extract_or_rows <- function(fit, label, n_obs) {
  sm <- summary(fit)$coefficients
  keep <- intersect(rownames(sm), c("internet_at_home", "device_tierPC_Laptop_Tablet", "device_tierNone", "exp_quintile_f5", "r105_urban", "tipe_wilayahKOTA"))
  lapply(keep, function(trm) {
    b <- sm[trm, 1]; se <- sm[trm, 2]; p <- sm[trm, 4]
    tibble(analysis = label, term = trm, n = n_obs,
           est = round(exp(b), 4), ci_low = round(exp(b - 1.96 * se), 4), ci_high = round(exp(b + 1.96 * se), 4),
           p_value = p, note = "SurveyGLM OR")
  }) %>% bind_rows()
}

track_a_audit <- bind_rows(
  bind_rows(ame_rows),
  extract_or_rows(fit_a_full, "Track_A_Full_2020_2023_OR", nrow(df_a)),
  extract_or_rows(fit_2021, "Period_2020_2021_R811_B_OR", nrow(df_a_2021)),
  extract_or_rows(fit_2223, "Period_2022_2023_R811_H_OR", nrow(df_a_2223))
)
write_csv(track_a_audit, file.path(TABLES_DIR, "r_audit_track_a_period_and_ame.csv"))
cat("=== 1. TRACK A PERIOD SPLIT & POOLED AME ===\n")
print(as.data.frame(track_a_audit), row.names = FALSE)

# ==============================================================================
# 2. Global Moran's I Spatial Weights Matrix Sensitivity (Queen vs kNN-4 vs InvDist)
# ==============================================================================
gj <- fromJSON(file.path(REPO_ROOT, "config", "jabar_27_kabkota.geojson"), simplifyVector = FALSE)
pts <- bind_rows(lapply(gj$features, function(f) {
  tibble(kode_bps = as.character(f$properties$kode_bps),
         lon = as.numeric(f$properties$centroid_lon),
         lat = as.numeric(f$properties$centroid_lat))
})) %>% arrange(kode_bps)
codes <- pts$kode_bps
n <- length(codes)

# Matrix 1: Queen
adj <- fromJSON(file.path(REPO_ROOT, "config", "jabar_queen_adjacency.json"))$adjacency
A_queen <- matrix(0, n, n, dimnames = list(codes, codes))
for (u in names(adj)) for (v in adj[[u]]) A_queen[u, v] <- 1
W_queen <- A_queen / rowSums(A_queen)

# Pairwise Euclidean/Haversine-scaled centroid distance matrix (km approx)
dist_mat <- matrix(0, n, n, dimnames = list(codes, codes))
for (i in 1:n) {
  for (j in 1:n) {
    if (i != j) {
      dx <- (pts$lon[i] - pts$lon[j]) * 111.32 * cos((pts$lat[i] + pts$lat[j]) * pi / 360)
      dy <- (pts$lat[i] - pts$lat[j]) * 110.57
      dist_mat[i, j] <- sqrt(dx^2 + dy^2)
    }
  }
}

# Matrix 2: k-NN (k = 4) row-standardized
A_knn4 <- matrix(0, n, n, dimnames = list(codes, codes))
for (i in 1:n) {
  ord <- order(dist_mat[i, ])
  nbrs <- ord[ord != i][1:4]
  A_knn4[i, nbrs] <- 1
}
W_knn4 <- A_knn4 / rowSums(A_knn4)

# Matrix 3: Inverse distance (1 / d_ij) row-standardized
A_invd <- ifelse(dist_mat > 0, 1 / dist_mat, 0)
W_invd <- A_invd / rowSums(A_invd)

calc_moran <- function(x, W, n_perm = 9999L, seed = 42L) {
  n <- length(x); z <- x - mean(x); m2 <- sum(z^2); S0 <- sum(W)
  I_obs <- (n / S0) * as.numeric(t(z) %*% W %*% z) / m2
  E_I <- -1 / (n - 1)
  S1 <- 0.5 * sum((W + t(W))^2); S2 <- sum((rowSums(W) + colSums(W))^2)
  b2 <- (sum(z^4) / n) / ((m2 / n)^2)
  var_I <- (n * ((n^2 - 3*n + 3)*S1 - n*S2 + 3*S0^2) - b2 * ((n^2 - n)*S1 - 2*n*S2 + 6*S0^2)) / ((n - 1)*(n - 2)*(n - 3)*S0^2) - E_I^2
  z_norm <- (I_obs - E_I) / sqrt(max(var_I, 1e-18))
  p_norm <- 2 * (1 - pnorm(abs(z_norm)))
  set.seed(seed); obs_abs <- abs(I_obs - E_I); ext <- 0L
  for (b in seq_len(n_perm)) {
    zp <- sample(z)
    Ip <- (n / S0) * as.numeric(t(zp) %*% W %*% zp) / m2
    if (abs(Ip - E_I) >= obs_abs - 1e-15) ext <- ext + 1L
  }
  tibble(moran_i = round(I_obs, 4), z_norm = round(z_norm, 3), p_norm_2s = round(p_norm, 4), p_perm_2s = round((ext + 1) / (n_perm + 1), 4))
}

r_ra <- read_csv(file.path(TABLES_DIR, "r_track_a_ranef.csv"), show_col_types = FALSE) %>% mutate(kode_bps = as.character(kode_bps))
r_rb <- read_csv(file.path(TABLES_DIR, "r_track_b_ranef.csv"), show_col_types = FALSE) %>% mutate(kode_bps = as.character(kode_bps))

ranef_targets <- list(
  Track_A_M3_OL   = r_ra %>% filter(model == "M3_Context_Wave") %>% slice(match(codes, kode_bps)),
  Track_B_M3_R812 = r_rb %>% filter(model == "M3_Context_Wave", outcome == "ict_literacy") %>% slice(match(codes, kode_bps)),
  Track_B_M3_OL   = r_rb %>% filter(model == "M3_Context_Wave", outcome == "online_learning") %>% slice(match(codes, kode_bps))
)

w_mats <- list(Queen = W_queen, kNN_4 = W_knn4, Inv_Dist = W_invd)
moran_sens <- bind_rows(lapply(names(ranef_targets), function(tnm) {
  df_t <- ranef_targets[[tnm]]
  u <- df_t$u_hat; u_se <- df_t$u_se
  bind_rows(lapply(names(w_mats), function(wnm) {
    calc_moran(u, w_mats[[wnm]]) %>%
      mutate(target = tnm, weight_matrix = wnm,
             u_min = round(min(u), 3), u_max = round(max(u), 3),
             u_sd = round(sd(u), 3), u_median_se = round(median(u_se), 3), .before = 1)
  }))
}))
write_csv(moran_sens, file.path(TABLES_DIR, "r_moran_weights_sensitivity.csv"))
cat("\n=== 2. MORAN'S I SPATIAL WEIGHTS SENSITIVITY (27 KAB/KOTA) ===\n")
print(as.data.frame(moran_sens), row.names = FALSE)

# ==============================================================================
# 3. R811_K Rare-Events & Sparse-Cell Stability Audit
# ==============================================================================
env_lines <- readLines(file.path(REPO_ROOT, ".env"), warn = FALSE)
SUSENAS_ROOT <- trimws(gsub('^"|"$', "", sub("^SUSENAS_ROOT=", "", grep("^SUSENAS_ROOT=", env_lines, value = TRUE)[1])))

r811k_df <- bind_rows(lapply(c(2022, 2023), function(yr) {
  p <- file.path(SUSENAS_ROOT, as.character(yr), "csv", "KOR", paste0(yr, " Maret JABAR - SUSENAS KOR INDIVIDU PART1.csv"))
  raw <- read_csv(p, col_types = cols_only(URUT = col_character(), R401 = col_character(), R811_K = col_character()), show_col_types = FALSE)
  tibble(student_uid = paste0(yr, "_", trimws(raw$URUT), "_", trimws(raw$R401)),
         digital_content_creation = as.integer(toupper(trimws(coalesce(raw$R811_K, ""))) == "K"))
}))

m_k <- df_b %>% left_join(r811k_df, by = "student_uid")
cnt_tbl <- m_k %>%
  group_by(tahun, device_tier) %>%
  summarise(n = n(), events = sum(digital_content_creation), unweighted_pct = round(mean(digital_content_creation) * 100, 2), .groups = "drop")

# Fit 3 stability models: Full, Device-users only (excl. None), 2023-only device-users
des_full <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = m_k, nest = TRUE)
m_k_dev  <- m_k %>% filter(device_tier != "None") %>% mutate(device_tier = droplevels(device_tier))
des_dev  <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = m_k_dev, nest = TRUE)
m_k_2023 <- m_k_dev %>% filter(tahun == 2023)
des_2023 <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = m_k_2023, nest = TRUE)

fml_k <- digital_content_creation ~ age_c + female + school_tier + school_sector + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2023
fml_k23 <- digital_content_creation ~ age_c + female + school_tier + school_sector + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah

f1 <- svyglm(fml_k, design = des_full, family = quasibinomial())
f2 <- svyglm(fml_k, design = des_dev, family = quasibinomial())
f3 <- svyglm(fml_k23, design = des_2023, family = quasibinomial())

ext_k <- function(fit, lbl, n_obs, ev_obs) {
  sm <- summary(fit)$coefficients
  keep <- intersect(rownames(sm), c("device_tierPC_Laptop_Tablet", "internet_at_home", "y2023"))
  lapply(keep, function(trm) {
    b <- sm[trm, 1]; se <- sm[trm, 2]; p <- sm[trm, 4]
    tibble(spec = lbl, term = trm, n = n_obs, events = ev_obs,
           or = round(exp(b), 4), ci_low = round(exp(b - 1.96 * se), 4), ci_high = round(exp(b + 1.96 * se), 4), p_value = p)
  }) %>% bind_rows()
}

r811k_stab <- bind_rows(
  ext_k(f1, "1_Full_TrackB_N14063", nrow(m_k), sum(m_k$digital_content_creation)),
  ext_k(f2, "2_DeviceUsersOnly_ExclNone", nrow(m_k_dev), sum(m_k_dev$digital_content_creation)),
  ext_k(f3, "3_2023Only_DeviceUsersOnly", nrow(m_k_2023), sum(m_k_2023$digital_content_creation))
)
write_csv(r811k_stab, file.path(TABLES_DIR, "r_audit_r811k_stability.csv"))
cat("\n=== 3. R811_K UNWEIGHTED EVENT COUNTS ===\n")
print(as.data.frame(cnt_tbl), row.names = FALSE)
cat("\n=== 3b. R811_K STABILITY SENSITIVITY ===\n")
print(as.data.frame(r811k_stab), row.names = FALSE)
