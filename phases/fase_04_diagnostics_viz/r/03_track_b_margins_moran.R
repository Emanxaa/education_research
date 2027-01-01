# ==============================================================================
# Phase 4 Extension (R Side-by-Side):
#   1. Track B Counterfactual G-Computation Predicted Probabilities & AME
#      (delta-method SE via survey::svyglm) for BOTH `ict_literacy` (R812) and
#      `online_learning` (R811_H).
#   2. Pure Matrix Algebra Global Moran's I (zero blocked DLLs) across West Java's
#      27 Kabupaten/Kota using `config/jabar_queen_adjacency.json` (9,999 perms).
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
REPO_ROOT <- normalizePath(file.path(SCRIPT_DIR, "..", "..", ".."), winslash = "/")
TABLES_DIR <- file.path(REPO_ROOT, "tables")

# ---- Load Track B ----
con <- dbConnect(SQLite(), file.path(REPO_ROOT, "data", "master_j2_t1_digital_learning.sqlite"))
df_b <- dbGetQuery(con, "SELECT * FROM fact_secondary_students WHERE in_track_b_formal = 1")
dbDisconnect(con)

df_b <- df_b %>%
  mutate(
    age_c = age - 15,
    hh_size_c = hh_size - 4,
    y2023 = as.integer(tahun == 2023),
    school_tier = relevel(factor(school_tier, levels = c("Junior_Secondary", "Senior_General", "Senior_Vocational")), ref = "Junior_Secondary"),
    school_sector = relevel(factor(school_sector, levels = c("Negeri", "Swasta")), ref = "Negeri"),
    device_tier = relevel(factor(device_tier, levels = c("HP_Only", "None", "PC_Laptop_Tablet")), ref = "HP_Only"),
    exp_quintile_f = relevel(factor(as.integer(exp_quintile), levels = 1:5), ref = "1"),
    krt_edu_cat = relevel(factor(krt_edu_cat, levels = c("Primary_SD", "No_Primary", "Junior_SMP", "Senior_SMA_SMK", "Tertiary_Univ")), ref = "Primary_SD"),
    tipe_wilayah = relevel(factor(tipe_wilayah, levels = c("KABUPATEN", "KOTA")), ref = "KABUPATEN")
  )

des <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = df_b, nest = TRUE)
w_norm <- df_b$weind / sum(df_b$weind)

gcomp_eval <- function(fit, rhs_fml, data_df, set_list, w_n) {
  cf <- data_df
  for (nm in names(set_list)) {
    val <- set_list[[nm]]
    if (is.factor(data_df[[nm]])) {
      cf[[nm]] <- factor(rep(as.character(val), nrow(cf)), levels = levels(data_df[[nm]]))
    } else {
      cf[[nm]] <- val
    }
  }
  Xc <- model.matrix(rhs_fml, data = cf)
  beta <- coef(fit)
  eta <- pmax(pmin(as.numeric(Xc %*% beta), 30), -30)
  p <- plogis(eta)
  pr <- sum(w_n * p)
  grad <- as.numeric(colSums((w_n * p * (1 - p)) * Xc))
  list(pr = pr, grad = grad)
}

margin_rows <- list()
for (outcome in c("ict_literacy", "online_learning")) {
  rhs_fml <- ~ age_c + female + school_tier + school_sector + has_kip + has_pip +
    device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female +
    hh_size_c + r105_urban + tipe_wilayah + y2023
  fml <- as.formula(paste(outcome, deparse(rhs_fml, width.cutoff = 500)))
  fit <- svyglm(fml, design = des, family = quasibinomial())
  V <- vcov(fit)

  add_lvl <- function(grp, lbl, s_list) {
    ev <- gcomp_eval(fit, rhs_fml, df_b, s_list, w_norm)
    se <- sqrt(max(as.numeric(t(ev$grad) %*% V %*% ev$grad), 0))
    margin_rows[[length(margin_rows) + 1L]] <<- tibble(
      outcome = outcome, metric_type = "predicted_prob", factor = grp, level = lbl,
      est_pct = round(ev$pr * 100, 4), se_pct = round(se * 100, 4),
      ci_low = round((ev$pr - 1.96 * se) * 100, 4), ci_high = round((ev$pr + 1.96 * se) * 100, 4)
    )
    ev
  }
  add_ame <- function(grp, lbl, e1, e0) {
    diff <- e1$pr - e0$pr
    gd <- e1$grad - e0$grad
    se <- sqrt(max(as.numeric(t(gd) %*% V %*% gd), 0))
    margin_rows[[length(margin_rows) + 1L]] <<- tibble(
      outcome = outcome, metric_type = "ame_pp", factor = grp, level = lbl,
      est_pct = round(diff * 100, 4), se_pct = round(se * 100, 4),
      ci_low = round((diff - 1.96 * se) * 100, 4), ci_high = round((diff + 1.96 * se) * 100, 4)
    )
  }

  e_hp <- add_lvl("device_tier", "HP_Only", list(device_tier = "HP_Only"))
  e_pc <- add_lvl("device_tier", "PC_Laptop_Tablet", list(device_tier = "PC_Laptop_Tablet"))
  e_no <- add_lvl("device_tier", "None", list(device_tier = "None"))
  add_ame("device_tier", "PC_Laptop_Tablet - HP_Only", e_pc, e_hp)
  add_ame("device_tier", "None - HP_Only", e_no, e_hp)

  e_i0 <- add_lvl("internet_at_home", "No (0)", list(internet_at_home = 0))
  e_i1 <- add_lvl("internet_at_home", "Yes (1)", list(internet_at_home = 1))
  add_ame("internet_at_home", "Yes - No", e_i1, e_i0)

  q_ev <- list()
  for (q in 1:5) q_ev[[q]] <- add_lvl("exp_quintile_f", paste0("Q", q), list(exp_quintile_f = as.character(q)))
  add_ame("exp_quintile_f", "Q5 - Q1", q_ev[[5]], q_ev[[1]])

  e_tj <- add_lvl("school_tier", "Junior_Secondary", list(school_tier = "Junior_Secondary"))
  e_tg <- add_lvl("school_tier", "Senior_General", list(school_tier = "Senior_General"))
  e_tv <- add_lvl("school_tier", "Senior_Vocational", list(school_tier = "Senior_Vocational"))
  add_ame("school_tier", "Senior_General - Junior_Secondary", e_tg, e_tj)
  add_ame("school_tier", "Senior_Vocational - Junior_Secondary", e_tv, e_tj)

  e_sn <- add_lvl("school_sector", "Negeri", list(school_sector = "Negeri"))
  e_ss <- add_lvl("school_sector", "Swasta", list(school_sector = "Swasta"))
  add_ame("school_sector", "Swasta - Negeri", e_ss, e_sn)

  for (yr in c(2022, 2023)) {
    yv <- as.integer(yr == 2023)
    for (dt in c("HP_Only", "PC_Laptop_Tablet", "None")) {
      add_lvl("device_tier_x_wave", paste0(dt, "_", yr), list(device_tier = dt, y2023 = yv))
    }
  }
}

out_m <- file.path(TABLES_DIR, "r_predicted_margins_track_b.csv")
write_csv(bind_rows(margin_rows), out_m)
cat(sprintf("Saved: %s (%d rows)\n", out_m, length(margin_rows)))

# ---- B. Pure Matrix Algebra Global Moran's I ----
wil <- fromJSON(file.path(REPO_ROOT, "config", "master_wilayah.json"))
codes <- sort(as.character(wil$kabupaten_kota_jabar$kode_bps))
n <- length(codes)
adj <- fromJSON(file.path(REPO_ROOT, "config", "jabar_queen_adjacency.json"))$adjacency
A <- matrix(0, n, n, dimnames = list(codes, codes))
for (u in names(adj)) {
  for (v in adj[[u]]) A[u, v] <- 1
}
stopifnot(all(A == t(A)), all(diag(A) == 0), all(rowSums(A) >= 1))
W <- A / rowSums(A)

calc_moran <- function(x, W, n_perm = 9999L, seed = 42L) {
  n <- length(x)
  z <- x - mean(x)
  m2 <- sum(z^2)
  S0 <- sum(W)
  I_obs <- (n / S0) * as.numeric(t(z) %*% W %*% z) / m2
  E_I <- -1 / (n - 1)
  S1 <- 0.5 * sum((W + t(W))^2)
  S2 <- sum((rowSums(W) + colSums(W))^2)
  b2 <- (sum(z^4) / n) / ((m2 / n)^2)
  A_t <- n * ((n^2 - 3 * n + 3) * S1 - n * S2 + 3 * S0^2)
  B_t <- b2 * ((n^2 - n) * S1 - 2 * n * S2 + 6 * S0^2)
  C_t <- (n - 1) * (n - 2) * (n - 3) * S0^2
  var_I <- (A_t - B_t) / C_t - E_I^2
  z_norm <- (I_obs - E_I) / sqrt(max(var_I, 1e-18))
  p_norm <- 2 * (1 - pnorm(abs(z_norm)))
  set.seed(seed)
  obs_abs <- abs(I_obs - E_I)
  ext <- 0L
  for (b in seq_len(n_perm)) {
    zp <- sample(z)
    Ip <- (n / S0) * as.numeric(t(zp) %*% W %*% zp) / m2
    if (abs(Ip - E_I) >= obs_abs - 1e-15) ext <- ext + 1L
  }
  p_perm <- (ext + 1) / (n_perm + 1)
  tibble(n_units = n, moran_i = I_obs, expected_i = E_I, var_rand = var_I,
         z_norm = z_norm, p_norm_2s = p_norm, p_perm_2s = p_perm,
         n_perm = n_perm, seed = seed)
}

r_ra <- read_csv(file.path(TABLES_DIR, "r_track_a_ranef.csv"), show_col_types = FALSE) %>% mutate(kode_bps = as.character(kode_bps))
r_rb <- read_csv(file.path(TABLES_DIR, "r_track_b_ranef.csv"), show_col_types = FALSE) %>% mutate(kode_bps = as.character(kode_bps))
agg <- read_csv(file.path(REPO_ROOT, "data", "agg_kabkota_wave_summary.csv"), show_col_types = FALSE) %>% mutate(kode_bps = as.character(kode_bps))

get_vec <- function(df, col) df$u_hat[match(codes, df$kode_bps)]
targets <- list(
  Track_A_M3_online_learning_u_hat = get_vec(r_ra %>% filter(model == "M3_Context_Wave")),
  Track_B_M3_ict_literacy_u_hat = get_vec(r_rb %>% filter(model == "M3_Context_Wave", outcome == "ict_literacy")),
  Track_B_M3_online_learning_u_hat = get_vec(r_rb %>% filter(model == "M3_Context_Wave", outcome == "online_learning")),
  Raw_2023_structured_ict_pct = (agg %>% filter(tahun == 2023))$weighted_ict_literacy_pct[match(codes, (agg %>% filter(tahun == 2023))$kode_bps)],
  Raw_2023_online_learning_pct = (agg %>% filter(tahun == 2023))$weighted_online_learning_pct[match(codes, (agg %>% filter(tahun == 2023))$kode_bps)]
)

moran_df <- bind_rows(lapply(names(targets), function(nm) {
  calc_moran(targets[[nm]], W) %>% mutate(target = nm, .before = 1)
}))
out_sp <- file.path(TABLES_DIR, "r_spatial_moran_i.csv")
write_csv(moran_df, out_sp)
cat(sprintf("Saved: %s\n", out_sp))
cat("\n=== R GLOBAL MORAN'S I (QUEEN CONTIGUITY, 27 KAB/KOTA) ===\n")
print(as.data.frame(moran_df), digits = 5, row.names = FALSE)
