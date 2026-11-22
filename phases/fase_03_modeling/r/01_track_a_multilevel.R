# ==============================================================================
# Fase 3 (R Side-by-Side): Track A Multilevel Logistic Regression (2020-2023)
# Outcome Y1 = online_learning (N = 28,556 siswa menengah formal di 27 Kab/Kota)
# ==============================================================================

suppressPackageStartupMessages({
  library(dplyr)
})

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  f <- grep("^--file=", args, value = TRUE)
  if (length(f) > 0) dirname(normalizePath(sub("^--file=", "", f[1]), winslash = "/")) else getwd()
}

SCRIPT_DIR <- get_script_dir()
source(file.path(SCRIPT_DIR, "modeling_utils.R"))

REPO_ROOT <- find_repo_root(SCRIPT_DIR)
TABLES_DIR <- file.path(REPO_ROOT, "tables")
dir.create(TABLES_DIR, recursive = TRUE, showWarnings = FALSE)

df <- prepare_analytic_data("A")

specs <- list(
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

coef_list <- list()
fit_list <- list()
ranef_list <- list()
tau2_null <- NULL

for (nm in names(specs)) {
  res <- fit_glmm_ri_r(df, specs[[nm]], weight_col = "weind_norm_kab")
  if (is.null(tau2_null)) tau2_null <- res$fit_stats$tau2
  pcv <- if (tau2_null > 0) (tau2_null - res$fit_stats$tau2) / tau2_null * 100.0 else 0.0

  res$coef$model <- nm
  res$coef$estimator <- res$fit_stats$engine
  res$fit_stats$model <- nm
  res$fit_stats$pcv_pct <- round(pcv, 2)
  res$ranef$model <- nm

  coef_list[[length(coef_list) + 1L]] <- res$coef
  fit_list[[length(fit_list) + 1L]] <- res$fit_stats
  ranef_list[[length(ranef_list) + 1L]] <- res$ranef
}

# Benchmark desain survei kompleks (survey::svyglm)
for (nm in c("M3_Context_Wave", "M4_Interactions")) {
  sv <- fit_design_survey_glm(df, specs[[nm]])
  sv$coef$model <- paste0(nm, "_SurveyGLM")
  sv$coef$estimator <- "survey::svyglm"
  coef_list[[length(coef_list) + 1L]] <- sv$coef
}

df_coef <- bind_rows(coef_list)
df_fit  <- bind_rows(fit_list) %>% select(model, engine, everything())
df_ranef <- bind_rows(ranef_list)

write.csv(df_coef, file.path(TABLES_DIR, "r_track_a_coef.csv"), row.names = FALSE)
write.csv(df_fit, file.path(TABLES_DIR, "r_track_a_fit.csv"), row.names = FALSE)
write.csv(df_ranef, file.path(TABLES_DIR, "r_track_a_ranef.csv"), row.names = FALSE)

cat("=== R TRACK A MODEL FIT SUMMARY ===\n")
print(df_fit)
