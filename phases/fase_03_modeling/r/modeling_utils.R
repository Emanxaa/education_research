# ==============================================================================
# Fase 3 (R Side-by-Side): Multilevel & Survey-Weighted Modeling Utilities
# Menyediakan wrapper portabel:
#   1. Complex-survey population-average GLM (`survey::svyglm`)
#   2. 2-Level Random-Intercept Logistic Regression (`lme4::glmer` jika DLL
#      diizinkan, atau `mgcv::gam(..., s(kode_bps, bs="re"), method="REML")`)
# ==============================================================================

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(survey)
  library(mgcv)
})

options(survey.lonely.psu = "adjust")

find_repo_root <- function(start_dir = getwd()) {
  cur <- normalizePath(start_dir, winslash = "/", mustWork = FALSE)
  for (i in 1:8) {
    if (file.exists(file.path(cur, "config", "master_wilayah.json")) &&
        dir.exists(file.path(cur, "data"))) {
      return(cur)
    }
    parent <- dirname(cur)
    if (identical(parent, cur)) break
    cur <- parent
  }
  stop("Root repositori tidak ditemukan.")
}

prepare_analytic_data <- function(track = "A", sqlite_path = NULL) {
  if (is.null(sqlite_path)) {
    sqlite_path <- file.path(find_repo_root(), "data", "master_j2_t1_digital_learning.sqlite")
  }
  flag_col <- if (toupper(track) == "A") "in_track_a_formal" else "in_track_b_formal"
  con <- dbConnect(RSQLite::SQLite(), sqlite_path)
  on.exit(dbDisconnect(con), add = TRUE)
  df <- dbGetQuery(con, sprintf("SELECT * FROM fact_secondary_students WHERE %s = 1", flag_col))

  yr_levels <- if (toupper(track) == "A") c("2020", "2021", "2022", "2023") else c("2022", "2023")
  df <- df %>%
    mutate(
      kode_bps = factor(kode_bps),
      age_c = age - 15.0,
      hh_size_c = hh_size - 4.0,
      exp_quintile_c = exp_quintile - 3.0,
      y2021 = as.integer(tahun == 2021L),
      y2022 = as.integer(tahun == 2022L),
      y2023 = as.integer(tahun == 2023L),
      school_tier = factor(school_tier, levels = c("Junior_Secondary", "Senior_General", "Senior_Vocational")),
      device_tier = factor(device_tier, levels = c("HP_Only", "None", "PC_Laptop_Tablet")),
      exp_quintile_f = factor(as.character(exp_quintile), levels = c("1", "2", "3", "4", "5")),
      krt_edu_cat = factor(krt_edu_cat, levels = c("Primary_SD", "No_Primary", "Junior_SMP", "Senior_SMA_SMK", "Tertiary_Univ")),
      tipe_wilayah = factor(tipe_wilayah, levels = c("KABUPATEN", "KOTA")),
      tahun_f = factor(as.character(tahun), levels = yr_levels)
    )
  if (toupper(track) == "B") {
    df$school_sector <- factor(df$school_sector, levels = c("Negeri", "Swasta"))
  }
  df
}

fit_design_survey_glm <- function(df, formula_obj) {
  des <- svydesign(
    ids = ~psu_wi1,
    strata = ~interaction(tahun, strata_code),
    weights = ~weind,
    data = df,
    nest = TRUE
  )
  fit <- svyglm(formula_obj, design = des, family = quasibinomial())
  sm <- summary(fit)$coefficients
  coef_df <- data.frame(
    term = rownames(sm),
    beta = sm[, "Estimate"],
    se = sm[, "Std. Error"],
    or = exp(sm[, "Estimate"]),
    ci_low = exp(sm[, "Estimate"] - 1.96 * sm[, "Std. Error"]),
    ci_high = exp(sm[, "Estimate"] + 1.96 * sm[, "Std. Error"]),
    t_stat = sm[, "t value"],
    p_value = sm[, "Pr(>|t|)"],
    stringsAsFactors = FALSE
  )
  list(fit = fit, coef = coef_df)
}

fit_glmm_ri_r <- function(df, fixed_formula, weight_col = "weind_norm_kab") {
  work <- df
  work$.__w__ <- as.numeric(work[[weight_col]])
  has_lme4 <- tryCatch(
    isTRUE(suppressPackageStartupMessages(requireNamespace("lme4", quietly = TRUE))),
    error = function(e) FALSE
  )

  if (has_lme4) {
    re_formula <- update(fixed_formula, . ~ . + (1 | kode_bps))
    fit <- suppressWarnings(lme4::glmer(
      re_formula, data = work, family = binomial(link = "logit"), weights = .__w__,
      control = lme4::glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
    ))
    sm <- summary(fit)$coefficients
    coef_df <- data.frame(
      term = rownames(sm), beta = sm[, 1], se = sm[, 2],
      or = exp(sm[, 1]), ci_low = exp(sm[, 1] - 1.96 * sm[, 2]), ci_high = exp(sm[, 1] + 1.96 * sm[, 2]),
      z_stat = sm[, 3], p_value = sm[, 4], stringsAsFactors = FALSE
    )
    tau2 <- as.numeric(lme4::VarCorr(fit)$kode_bps[1])
    re <- lme4::ranef(fit, condVar = TRUE)$kode_bps
    pv <- attr(re, "postVar")[1, 1, ]
    ranef_df <- data.frame(
      kode_bps = rownames(re), u_hat = round(re[, 1], 4), u_se = round(sqrt(pv), 4),
      or_cluster = round(exp(re[, 1]), 4),
      ci_low = round(exp(re[, 1] - 1.96 * sqrt(pv)), 4),
      ci_high = round(exp(re[, 1] + 1.96 * sqrt(pv)), 4),
      stringsAsFactors = FALSE
    )
    ll <- as.numeric(logLik(fit)); aic <- AIC(fit); bic <- BIC(fit)
    conv_ok <- length(fit@optinfo$conv$lme4$messages) == 0
    engine_name <- "lme4::glmer"
  } else {
    # Engine REML Binomial Mixed Model resmi bawaan R (`mgcv::gam` + `bs="re"`)
    # Kompatibel penuh pada Windows Application Control tanpa lme4.dll
    gam_formula <- update(fixed_formula, . ~ . + s(kode_bps, bs = "re"))
    fit <- suppressWarnings(mgcv::gam(
      gam_formula, data = work, family = binomial(link = "logit"),
      weights = .__w__, method = "REML"
    ))
    pt <- summary(fit)$p.table
    coef_df <- data.frame(
      term = rownames(pt), beta = pt[, "Estimate"], se = pt[, "Std. Error"],
      or = exp(pt[, "Estimate"]),
      ci_low = exp(pt[, "Estimate"] - 1.96 * pt[, "Std. Error"]),
      ci_high = exp(pt[, "Estimate"] + 1.96 * pt[, "Std. Error"]),
      z_stat = pt[, "z value"], p_value = pt[, "Pr(>|z|)"],
      stringsAsFactors = FALSE
    )
    vc <- suppressWarnings(mgcv::gam.vcomp(fit))
    tau <- as.numeric(vc$all[1])
    tau2 <- tau^2

    # Ekstrak koefisien efek acak 27 kode_bps + posterior Bayesian SE
    re_idx <- grep("^s\\(kode_bps\\)\\.", names(coef(fit)))
    stopifnot(length(re_idx) == nlevels(work$kode_bps))
    u_hat <- as.numeric(coef(fit)[re_idx])
    u_se  <- as.numeric(sqrt(diag(fit$Vp)[re_idx]))
    ranef_df <- data.frame(
      kode_bps = levels(work$kode_bps),
      u_hat = round(u_hat, 4),
      u_se = round(u_se, 4),
      or_cluster = round(exp(u_hat), 4),
      ci_low = round(exp(u_hat - 1.96 * u_se), 4),
      ci_high = round(exp(u_hat + 1.96 * u_se), 4),
      stringsAsFactors = FALSE
    )
    ll <- as.numeric(logLik(fit)); aic <- AIC(fit); bic <- BIC(fit)
    conv_ok <- isTRUE(fit$converged)
    engine_name <- "mgcv::gam(bs='re')"
  }

  icc <- tau2 / (tau2 + (pi^2) / 3.0)
  mor <- exp(sqrt(2.0 * tau2) * qnorm(0.75))
  fit_stats <- data.frame(
    n = nrow(work), n_clusters = nlevels(work$kode_bps), engine = engine_name,
    converged = conv_ok, tau2 = round(tau2, 5), tau = round(sqrt(tau2), 5),
    icc = round(icc, 5), mor = round(mor, 4),
    ll = round(ll, 2), aic = round(aic, 2), bic = round(bic, 2),
    stringsAsFactors = FALSE
  )
  list(fit = fit, coef = coef_df, fit_stats = fit_stats, ranef = ranef_df)
}
