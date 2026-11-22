# ==============================================================================
# Fase 3 (R Side-by-Side): Track B Multilevel Logistic Regression (2022-2023)
# Outcomes: ict_literacy (R812) dan online_learning (R811_H), N = 14,063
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

df <- prepare_analytic_data("B")

run_track_b <- function(outcome_col) {
  mk <- function(rhs) as.formula(paste(outcome_col, "~", rhs))
  specs <- list(
    M0_Null = mk("1"),
    M1_Student_School = mk("age_c + female + school_tier + school_sector + has_kip + has_pip"),
    M2_Device_SES = mk(
      "age_c + female + school_tier + school_sector + has_kip + has_pip +
       device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c"
    ),
    M3_Context_Wave = mk(
      "age_c + female + school_tier + school_sector + has_kip + has_pip +
       device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c +
       r105_urban + tipe_wilayah + y2023"
    ),
    M4_Interactions = mk(
      "age_c + female + school_tier + school_sector + has_kip + has_pip +
       device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c +
       r105_urban + tipe_wilayah + y2023 +
       exp_quintile_c:y2023 + exp_quintile_c:r105_urban + has_computer_device:y2023"
    )
  )

  c_list <- list(); f_list <- list(); r_list <- list()
  tau2_null <- NULL
  for (nm in names(specs)) {
    res <- fit_glmm_ri_r(df, specs[[nm]], weight_col = "weind_norm_kab")
    if (is.null(tau2_null)) tau2_null <- res$fit_stats$tau2
    pcv <- if (tau2_null > 0) (tau2_null - res$fit_stats$tau2) / tau2_null * 100.0 else 0.0

    res$coef$outcome <- outcome_col; res$coef$model <- nm; res$coef$estimator <- res$fit_stats$engine
    res$fit_stats$outcome <- outcome_col; res$fit_stats$model <- nm; res$fit_stats$pcv_pct <- round(pcv, 2)
    res$ranef$outcome <- outcome_col; res$ranef$model <- nm

    c_list[[length(c_list) + 1L]] <- res$coef
    f_list[[length(f_list) + 1L]] <- res$fit_stats
    r_list[[length(r_list) + 1L]] <- res$ranef
  }
  for (nm in c("M3_Context_Wave", "M4_Interactions")) {
    sv <- fit_design_survey_glm(df, specs[[nm]])
    sv$coef$outcome <- outcome_col
    sv$coef$model <- paste0(nm, "_SurveyGLM")
    sv$coef$estimator <- "survey::svyglm"
    c_list[[length(c_list) + 1L]] <- sv$coef
  }
  list(coef = bind_rows(c_list), fit = bind_rows(f_list), ranef = bind_rows(r_list))
}

b_ict <- run_track_b("ict_literacy")
b_ol  <- run_track_b("online_learning")

df_coef  <- bind_rows(b_ict$coef, b_ol$coef)
df_fit   <- bind_rows(b_ict$fit, b_ol$fit) %>% select(outcome, model, engine, everything())
df_ranef <- bind_rows(b_ict$ranef, b_ol$ranef)

write.csv(df_coef, file.path(TABLES_DIR, "r_track_b_coef.csv"), row.names = FALSE)
write.csv(df_fit, file.path(TABLES_DIR, "r_track_b_fit.csv"), row.names = FALSE)
write.csv(df_ranef, file.path(TABLES_DIR, "r_track_b_ranef.csv"), row.names = FALSE)

cat("=== R TRACK B MODEL FIT SUMMARY ===\n")
print(df_fit)
