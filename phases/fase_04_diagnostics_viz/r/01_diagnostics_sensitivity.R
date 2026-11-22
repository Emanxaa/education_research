# ==============================================================================
# Fase 4 (R Side-by-Side): Diagnostik Model (VIF, Rank ROC-AUC, Brier, Tjur R2)
# dan 4 Uji Sensitivitas Wajib pada M3_Context_Wave.
#
# Ekspor ke `tables/`:
#   - r_diagnostics_vif_auc.csv
#   - r_diagnostics_vif_terms.csv
#   - r_sensitivity_summary.csv
# ==============================================================================

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(car)
})

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  f <- grep("^--file=", args, value = TRUE)
  if (length(f) > 0) dirname(normalizePath(sub("^--file=", "", f[1]), winslash = "/")) else getwd()
}

SCRIPT_DIR <- get_script_dir()
PHASE3_R <- normalizePath(file.path(SCRIPT_DIR, "..", "..", "fase_03_modeling", "r"), winslash = "/")
source(file.path(PHASE3_R, "modeling_utils.R"))

REPO_ROOT <- find_repo_root(SCRIPT_DIR)
TABLES_DIR <- file.path(REPO_ROOT, "tables")

canon_term <- function(x) {
  vapply(strsplit(as.character(x), ":"), function(p) paste(sort(p), collapse = ":"), character(1))
}

mann_whitney_auc <- function(y_true, scores) {
  y_bin <- as.integer(y_true)
  n1 <- sum(y_bin == 1L)
  n0 <- sum(y_bin == 0L)
  if (n1 == 0L || n0 == 0L) return(NA_real_)
  r <- rank(scores, ties.method = "average")
  (sum(r[y_bin == 1L]) - n1 * (n1 + 1.0) / 2.0) / (as.numeric(n1) * as.numeric(n0))
}

compute_vif_table <- function(fml, df) {
  mm <- model.matrix(fml, data = df)
  cols <- setdiff(colnames(mm), "(Intercept)")
  if (length(cols) == 0L) return(list(max_vif = NA_real_, max_gvif = NA_real_, terms = data.frame()))
  if (length(cols) == 1L) {
    return(list(max_vif = 1.0, max_gvif = 1.0, terms = data.frame(term = cols, vif = 1.0, stringsAsFactors = FALSE)))
  }
  x_sub <- mm[, cols, drop = FALSE]
  vifs <- diag(solve(cor(x_sub)))
  # Check car::vif generalized VIF when at least 2 multi-term RHS predictors
  rhs_terms <- attr(terms(fml), "term.labels")
  max_gvif <- if (length(rhs_terms) >= 2L) {
    tryCatch({
      lm_proxy <- lm(fml, data = df)
      vt <- car::vif(lm_proxy)
      if (is.matrix(vt)) max(vt[, ncol(vt)]) else max(vt)
    }, error = function(e) max(vifs))
  } else max(vifs)

  list(
    max_vif = as.numeric(max(vifs)),
    max_gvif = as.numeric(max_gvif),
    terms = data.frame(term = cols, vif = round(as.numeric(vifs), 4), stringsAsFactors = FALSE)
  )
}

TRACK_A_SPECS <- list(
  M0_Null = online_learning ~ 1,
  M1_Student_School = online_learning ~ age_c + female + school_tier + has_kip + has_pip,
  M2_Device_SES = online_learning ~ age_c + female + school_tier + has_kip + has_pip +
    device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c,
  M3_Context_Wave = online_learning ~ age_c + female + school_tier + has_kip + has_pip +
    device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c +
    r105_urban + tipe_wilayah + y2021 + y2022 + y2023,
  M4_Interactions = online_learning ~ age_c + female + school_tier + has_kip + has_pip +
    device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c +
    r105_urban + tipe_wilayah + y2021 + y2022 + y2023 +
    exp_quintile_c:y2021 + exp_quintile_c:y2022 + exp_quintile_c:y2023 +
    exp_quintile_c:r105_urban +
    has_computer_device:y2021 + has_computer_device:y2022 + has_computer_device:y2023
)

get_track_b_specs <- function(outcome) {
  mk <- function(rhs) as.formula(paste(outcome, "~", rhs))
  list(
    M0_Null = mk("1"),
    M1_Student_School = mk("age_c + female + school_tier + school_sector + has_kip + has_pip"),
    M2_Device_SES = mk("age_c + female + school_tier + school_sector + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c"),
    M3_Context_Wave = mk("age_c + female + school_tier + school_sector + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2023"),
    M4_Interactions = mk("age_c + female + school_tier + school_sector + has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2023 + exp_quintile_c:y2023 + exp_quintile_c:r105_urban + has_computer_device:y2023")
  )
}

evaluate_model_diagnostics <- function(df, track, outcome_col, specs, coef_df, fit_df, ranef_df) {
  diag_rows <- list()
  vif_rows <- list()
  w_norm <- df$weind_norm_kab / sum(df$weind_norm_kab)
  y <- as.numeric(df[[outcome_col]])
  kode_chr <- as.character(df$kode_bps)

  for (nm in names(specs)) {
    fml <- specs[[nm]]
    mm <- model.matrix(fml, data = df)
    c_sub <- coef_df[coef_df$model == nm, ]
    if ("outcome" %in% names(c_sub)) c_sub <- c_sub[c_sub$outcome == outcome_col, ]
    c_sub$tc <- canon_term(c_sub$term)
    mm_tc <- canon_term(colnames(mm))
    beta_vec <- c_sub$beta[match(mm_tc, c_sub$tc)]

    r_sub <- ranef_df[ranef_df$model == nm, ]
    if ("outcome" %in% names(r_sub)) r_sub <- r_sub[r_sub$outcome == outcome_col, ]
    u_vec <- r_sub$u_hat[match(kode_chr, as.character(r_sub$kode_bps))]

    eta_marg <- as.numeric(mm %*% beta_vec)
    eta_cond <- eta_marg + u_vec
    p_marg <- plogis(eta_marg)
    p_cond <- plogis(eta_cond)

    auc_m <- mann_whitney_auc(y, p_marg)
    auc_c <- mann_whitney_auc(y, p_cond)
    tjur <- mean(p_cond[y == 1]) - mean(p_cond[y == 0])
    brier_w <- sum(w_norm * ((y - p_cond)^2))

    vf <- compute_vif_table(fml, df)
    if (nm %in% c("M3_Context_Wave", "M4_Interactions") && nrow(vf$terms) > 0) {
      vt <- vf$terms
      vt$track <- track; vt$outcome <- outcome_col; vt$model <- nm
      vif_rows[[length(vif_rows) + 1L]] <- vt
    }

    f_sub <- fit_df[fit_df$model == nm, ]
    if ("outcome" %in% names(f_sub)) f_sub <- f_sub[f_sub$outcome == outcome_col, ]
    fr <- f_sub[1, ]

    diag_rows[[length(diag_rows) + 1L]] <- data.frame(
      track = track, outcome = outcome_col, model = nm,
      n = fr$n, tau2 = fr$tau2, icc = fr$icc, mor = fr$mor, pcv_pct = fr$pcv_pct,
      aic = fr$aic, bic = fr$bic,
      max_vif = ifelse(is.na(vf$max_vif), NA_real_, round(vf$max_vif, 4)),
      max_gvif_adj = ifelse(is.na(vf$max_gvif), NA_real_, round(vf$max_gvif, 4)),
      auc_marginal = round(auc_m, 5), auc_conditional = round(auc_c, 5),
      tjur_r2_cond = round(tjur, 5), brier_weighted = round(brier_w, 5),
      stringsAsFactors = FALSE
    )
  }
  list(diag = bind_rows(diag_rows), vif_terms = bind_rows(vif_rows))
}

prepare_all_secondary <- function(track = "A") {
  sqlite_path <- file.path(REPO_ROOT, "data", "master_j2_t1_digital_learning.sqlite")
  where <- if (toupper(track) == "A") "tahun >= 2020" else "tahun >= 2022"
  con <- dbConnect(RSQLite::SQLite(), sqlite_path)
  on.exit(dbDisconnect(con), add = TRUE)
  df <- dbGetQuery(con, sprintf("SELECT * FROM fact_secondary_students WHERE %s", where))
  df <- df %>%
    mutate(
      kode_bps = factor(kode_bps),
      age_c = age - 15.0, hh_size_c = hh_size - 4.0, exp_quintile_c = exp_quintile - 3.0,
      y2021 = as.integer(tahun == 2021L), y2022 = as.integer(tahun == 2022L), y2023 = as.integer(tahun == 2023L),
      school_tier = factor(school_tier, levels = c("Junior_Secondary", "Senior_General", "Senior_Vocational")),
      device_tier = factor(device_tier, levels = c("HP_Only", "None", "PC_Laptop_Tablet")),
      exp_quintile_f = factor(as.character(exp_quintile), levels = c("1", "2", "3", "4", "5")),
      krt_edu_cat = factor(krt_edu_cat, levels = c("Primary_SD", "No_Primary", "Junior_SMP", "Senior_SMA_SMK", "Tertiary_Univ")),
      tipe_wilayah = factor(tipe_wilayah, levels = c("KABUPATEN", "KOTA"))
    )
  if (toupper(track) == "B") df$school_sector <- factor(df$school_sector, levels = c("Negeri", "Swasta"))
  df
}

coef_a  <- read.csv(file.path(TABLES_DIR, "r_track_a_coef.csv"), stringsAsFactors = FALSE)
fit_a   <- read.csv(file.path(TABLES_DIR, "r_track_a_fit.csv"), stringsAsFactors = FALSE)
ranef_a <- read.csv(file.path(TABLES_DIR, "r_track_a_ranef.csv"), stringsAsFactors = FALSE)
coef_b  <- read.csv(file.path(TABLES_DIR, "r_track_b_coef.csv"), stringsAsFactors = FALSE)
fit_b   <- read.csv(file.path(TABLES_DIR, "r_track_b_fit.csv"), stringsAsFactors = FALSE)
ranef_b <- read.csv(file.path(TABLES_DIR, "r_track_b_ranef.csv"), stringsAsFactors = FALSE)

df_a <- prepare_analytic_data("A")
df_b <- prepare_analytic_data("B")

res_a  <- evaluate_model_diagnostics(df_a, "A", "online_learning", TRACK_A_SPECS, coef_a, fit_a, ranef_a)
res_b1 <- evaluate_model_diagnostics(df_b, "B", "ict_literacy", get_track_b_specs("ict_literacy"), coef_b, fit_b, ranef_b)
res_b2 <- evaluate_model_diagnostics(df_b, "B", "online_learning", get_track_b_specs("online_learning"), coef_b, fit_b, ranef_b)

df_diag <- bind_rows(res_a$diag, res_b1$diag, res_b2$diag)
df_vif_terms <- bind_rows(res_a$vif_terms, res_b1$vif_terms, res_b2$vif_terms)

focal_terms <- c(
  "device_tierPC_Laptop_Tablet", "device_tierNone", "internet_at_home",
  "exp_quintile_f5", "r105_urban", "school_tierSenior_Vocational",
  "school_sectorSwasta", "internet_at_school"
)

sens_rows <- list()
append_sens <- function(track, outcome, sname, cdf, fmeta) {
  sub <- cdf[cdf$term %in% focal_terms, ]
  sens_rows[[length(sens_rows) + 1L]] <<- data.frame(
    track = track, outcome = outcome, sensitivity = sname, term = sub$term,
    n = fmeta$n, tau2 = fmeta$tau2, icc = fmeta$icc, mor = fmeta$mor,
    or = round(sub$or, 4), ci_low = round(sub$ci_low, 4), ci_high = round(sub$ci_high, 4),
    p_value = round(sub$p_value, 6), stringsAsFactors = FALSE
  )
}

add_trim_kab <- function(d) {
  d %>% group_by(tahun, kode_bps) %>% mutate(weind_trim_kab = weind_trim_p99 / mean(weind_trim_p99)) %>% ungroup()
}

# Track A sensitivities
df_a <- add_trim_kab(df_a)
df_a_all <- prepare_all_secondary("A")
append_sens("A", "online_learning", "S0_Baseline_M3",
            coef_a[coef_a$model == "M3_Context_Wave", ], fit_a[fit_a$model == "M3_Context_Wave", ][1, ])
for (s in list(
  list("S1_Trimmed_P99", df_a, TRACK_A_SPECS$M3_Context_Wave, "weind_trim_kab"),
  list("S2_Typical_Age_11_19", df_a %>% filter(is_typical_age_11_19 == 1), TRACK_A_SPECS$M3_Context_Wave, "weind_norm_kab"),
  list("S3_All_Secondary_Incl_NonFormal", df_a_all, TRACK_A_SPECS$M3_Context_Wave, "weind_norm_kab"),
  list("S4_Add_Internet_At_School", df_a, update(TRACK_A_SPECS$M3_Context_Wave, . ~ . + internet_at_school), "weind_norm_kab")
)) {
  rfit <- fit_glmm_ri_r(s[[2]], s[[3]], weight_col = s[[4]])
  append_sens("A", "online_learning", s[[1]], rfit$coef, rfit$fit_stats)
}

# Track B sensitivities
df_b <- add_trim_kab(df_b)
df_b_all <- prepare_all_secondary("B")
for (out in c("ict_literacy", "online_learning")) {
  append_sens("B", out, "S0_Baseline_M3",
              coef_b[coef_b$outcome == out & coef_b$model == "M3_Context_Wave", ],
              fit_b[fit_b$outcome == out & fit_b$model == "M3_Context_Wave", ][1, ])
  base_f <- get_track_b_specs(out)$M3_Context_Wave
  for (s in list(
    list("S1_Trimmed_P99", df_b, base_f, "weind_trim_kab"),
    list("S2_Typical_Age_11_19", df_b %>% filter(is_typical_age_11_19 == 1), base_f, "weind_norm_kab"),
    list("S3_All_Secondary_Incl_NonFormal", df_b_all, base_f, "weind_norm_kab"),
    list("S4_Add_Internet_At_School", df_b, update(base_f, . ~ . + internet_at_school), "weind_norm_kab")
  )) {
    rfit <- fit_glmm_ri_r(s[[2]], s[[3]], weight_col = s[[4]])
    append_sens("B", out, s[[1]], rfit$coef, rfit$fit_stats)
  }
}

df_sens <- bind_rows(sens_rows)
write.csv(df_diag, file.path(TABLES_DIR, "r_diagnostics_vif_auc.csv"), row.names = FALSE)
write.csv(df_vif_terms, file.path(TABLES_DIR, "r_diagnostics_vif_terms.csv"), row.names = FALSE)
write.csv(df_sens, file.path(TABLES_DIR, "r_sensitivity_summary.csv"), row.names = FALSE)

cat("=== R PHASE 4 DIAGNOSTICS (VIF < 5, ROC-AUC, BRIER, TJUR R2) ===\n")
print(df_diag %>% select(track, outcome, model, max_vif, max_gvif_adj, auc_marginal, auc_conditional, tjur_r2_cond, brier_weighted))
cat("\n=== R PHASE 4 SENSITIVITY SUMMARY (PC_Laptop_Tablet) ===\n")
print(df_sens %>% filter(term == "device_tierPC_Laptop_Tablet"))
