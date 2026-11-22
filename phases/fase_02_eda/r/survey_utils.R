# ==============================================================================
# Fase 2 (R Side-by-Side): Complex-Survey EDA Utilities
# Menggunakan package resmi `survey` (svydesign + svymean + svycontrast)
# ==============================================================================

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(survey)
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

load_tables <- function(sqlite_path = NULL) {
  if (is.null(sqlite_path)) {
    sqlite_path <- file.path(find_repo_root(), "data", "master_j2_t1_digital_learning.sqlite")
  }
  con <- dbConnect(RSQLite::SQLite(), sqlite_path)
  on.exit(dbDisconnect(con), add = TRUE)
  list(
    stu = dbReadTable(con, "fact_secondary_students"),
    hh  = dbReadTable(con, "fact_household_context"),
    agg = dbReadTable(con, "agg_kabkota_wave_summary")
  )
}

make_wave_design <- function(df_wave) {
  svydesign(
    ids = ~psu_wi1,
    strata = ~strata_code,
    weights = ~weind,
    data = df_wave,
    nest = TRUE
  )
}

svy_mean_ci <- function(df_wave, value_col, domain_mask = NULL, scale = 1.0) {
  if (is.null(domain_mask)) domain_mask <- rep(TRUE, nrow(df_wave))
  valid <- !is.na(df_wave[[value_col]]) & domain_mask
  n_sub <- sum(valid)
  if (n_sub == 0L) {
    return(list(n = 0L, pop = 0, n_eff = 0, est = NA_real_, se = NA_real_, ci_low = NA_real_, ci_high = NA_real_))
  }

  work <- df_wave
  work$.__val__ <- ifelse(is.na(work[[value_col]]), 0, as.numeric(work[[value_col]]))
  work$.__dom__ <- valid

  des <- make_wave_design(work)
  des_sub <- subset(des, .__dom__)

  est_obj <- svymean(~.__val__, des_sub)
  est <- as.numeric(coef(est_obj)[1])
  se  <- as.numeric(SE(est_obj)[1])
  w_sub <- work$weind[valid]
  w_sum <- sum(w_sub)
  n_eff <- (w_sum^2) / sum(w_sub^2)

  lo <- est - 1.96 * se
  hi <- est + 1.96 * se
  if (scale == 100.0) {
    lo <- max(0.0, lo)
    hi <- min(1.0, hi)
  }
  list(
    n = n_sub, pop = w_sum, n_eff = n_eff,
    est = est * scale, se = se * scale,
    ci_low = lo * scale, ci_high = hi * scale
  )
}

svy_subgroup_grid <- function(df_formal, outcome_col, group_col) {
  out_list <- list()
  for (yr in sort(unique(df_formal$tahun))) {
    g <- df_formal[df_formal$tahun == yr, , drop = FALSE]
    if (all(is.na(g[[outcome_col]]))) next
    lvls <- sort(unique(g[[group_col]]))
    for (v in lvls) {
      st <- svy_mean_ci(g, outcome_col, domain_mask = (g[[group_col]] == v), scale = 100.0)
      row <- data.frame(
        tahun = as.integer(yr),
        group_val = v,
        n = st$n,
        n_eff = round(st$n_eff, 1),
        pct = round(st$est, 2),
        se_pct = round(st$se, 3),
        ci_low = round(st$ci_low, 2),
        ci_high = round(st$ci_high, 2),
        stringsAsFactors = FALSE
      )
      names(row)[2] <- group_col
      out_list[[length(out_list) + 1L]] <- row
    }
  }
  bind_rows(out_list)
}

svy_diff_wald_test <- function(df_wave, outcome_col, mask_high, mask_low) {
  work <- df_wave
  valid_y <- !is.na(work[[outcome_col]])
  m1 <- as.logical(mask_high) & valid_y
  m0 <- as.logical(mask_low) & valid_y
  work$.__y__ <- ifelse(valid_y, as.numeric(work[[outcome_col]]), 0)
  work$.__grp__ <- ifelse(m1, "HIGH", ifelse(m0, "LOW", "OTHER"))

  des <- make_wave_design(work)
  des_pair <- subset(des, .__grp__ %in% c("HIGH", "LOW"))
  by_obj <- svyby(~.__y__, ~.__grp__, des_pair, svymean, covmat = TRUE)
  c_obj <- svycontrast(by_obj, quote(HIGH - LOW))

  diff_pp <- as.numeric(coef(c_obj)[1]) * 100.0
  se_pp   <- as.numeric(SE(c_obj)[1]) * 100.0
  z_val   <- diff_pp / se_pp
  p_val   <- 2.0 * (1.0 - pnorm(abs(z_val)))

  p_h <- as.numeric(by_obj$`.__y__`[by_obj$`.__grp__` == "HIGH"]) * 100.0
  p_l <- as.numeric(by_obj$`.__y__`[by_obj$`.__grp__` == "LOW"]) * 100.0

  data.frame(
    pct_high = round(p_h, 2),
    pct_low = round(p_l, 2),
    diff_pp = round(diff_pp, 2),
    se_diff_pp = round(se_pp, 3),
    ci_low_pp = round(diff_pp - 1.96 * se_pp, 2),
    ci_high_pp = round(diff_pp + 1.96 * se_pp, 2),
    z_stat = round(z_val, 3),
    p_value = p_val,
    stringsAsFactors = FALSE
  )
}
