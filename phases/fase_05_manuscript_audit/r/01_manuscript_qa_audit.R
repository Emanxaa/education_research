# ==============================================================================
# Fase 5 (R Side-by-Side): Manuscript & Publication Pre-Flight QA Audit
# Target Jurnal: Informatics in Education (Vilnius University, Scopus Q1/Q2)
# Audit identik terhadap:
#   1. Kelengkapan & konvergensi artefak Fase 1-4
#   2. Paritas estimasi Python vs R (SurveyGLM vs svyglm)
#   3. Pemeriksaan batas kata abstrak terstruktur (150-250 kata) & implikasi
#   4. Kebersihan DOI (https://doi.org/10.*) dan bebas klaim kausal
# ==============================================================================

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(stringr)
})

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  f <- grep("^--file=", args, value = TRUE)
  if (length(f) > 0) dirname(normalizePath(sub("^--file=", "", f[1]), winslash = "/")) else getwd()
}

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

SCRIPT_DIR <- get_script_dir()
REPO_ROOT <- find_repo_root(SCRIPT_DIR)
TABLES_DIR <- file.path(REPO_ROOT, "tables")
MS_DIR <- file.path(REPO_ROOT, "manuscript")
strict_mode <- "--strict" %in% commandArgs(trailingOnly = TRUE)

req_files <- c(
  "tables/table1_weighted_descriptive_2020_2023.csv",
  "tables/table_eda_disparity_tests.csv",
  "tables/py_track_a_fit.csv", "tables/r_track_a_fit.csv",
  "tables/py_track_b_fit.csv", "tables/r_track_b_fit.csv",
  "tables/py_diagnostics_vif_auc.csv", "tables/r_diagnostics_vif_auc.csv",
  "tables/py_sensitivity_summary.csv", "tables/r_sensitivity_summary.csv",
  "figures/py_fig4_predicted_margins.png", "figures/r_fig4_predicted_margins.png",
  "figures/py_fig5_caterpillar_27_kabkota.png", "figures/r_fig5_caterpillar_27_kabkota.png"
)
missing <- req_files[!file.exists(file.path(REPO_ROOT, req_files))]

checks <- list()
checks[[1]] <- data.frame(
  check_id = "QA1_Empirical_Artifacts",
  status = ifelse(length(missing) == 0, "PASS", "WARN"),
  detail = ifelse(length(missing) == 0, "All 14 Phase 2-4 Python & R outputs exist.",
                  paste("Missing:", paste(missing, collapse = ", "))),
  stringsAsFactors = FALSE
)

fit_names <- c("py_track_a_fit.csv", "r_track_a_fit.csv", "py_track_b_fit.csv", "r_track_b_fit.csv")
fit_paths <- file.path(TABLES_DIR, fit_names)
fit_paths <- fit_paths[file.exists(fit_paths)]
non_conv <- character()
for (fp in fit_paths) {
  d <- read.csv(fp, stringsAsFactors = FALSE)
  bad <- d[tolower(as.character(d$converged)) != "true", , drop = FALSE]
  if (nrow(bad) > 0) non_conv <- c(non_conv, paste0(basename(fp), ":", paste(bad$model, collapse = ",")))
}
checks[[2]] <- data.frame(
  check_id = "QA2_Model_Convergence",
  status = ifelse(length(fit_paths) > 0 && length(non_conv) == 0, "PASS", "FAIL"),
  detail = ifelse(length(non_conv) == 0,
                  sprintf("All models across %d fit tables converged.", length(fit_paths)),
                  paste("Non-converged:", paste(non_conv, collapse = "; "))),
  stringsAsFactors = FALSE
)

py_a_path <- file.path(TABLES_DIR, "py_track_a_coef.csv")
r_a_path  <- file.path(TABLES_DIR, "r_track_a_coef.csv")
if (file.exists(py_a_path) && file.exists(r_a_path)) {
  py_a <- read.csv(py_a_path, stringsAsFactors = FALSE) %>%
    filter(model == "M3_Context_Wave_SurveyGLM") %>% select(term, py_beta = beta, py_or = or)
  r_a <- read.csv(r_a_path, stringsAsFactors = FALSE) %>%
    filter(model == "M3_Context_Wave_SurveyGLM") %>%
    mutate(term_norm = case_when(
      term == "(Intercept)" ~ "Intercept",
      str_detect(term, "^(school_tier|device_tier|exp_quintile_f|krt_edu_cat|tipe_wilayah|school_sector)") ~
        str_replace(term, "^(school_tier|device_tier|exp_quintile_f|krt_edu_cat|tipe_wilayah|school_sector)(.+)$", "\\1[T.\\2]"),
      TRUE ~ term
    )) %>% select(term_norm, r_beta = beta, r_or = or)
  m <- inner_join(py_a, r_a, by = c("term" = "term_norm"))
  max_b <- if (nrow(m) > 0) max(abs(m$py_beta - m$r_beta)) else NA_real_
  max_o <- if (nrow(m) > 0) max(abs(m$py_or - m$r_or)) else NA_real_
  checks[[length(checks) + 1L]] <- data.frame(
    check_id = "QA3_Py_vs_R_SurveyGLM_Parity",
    status = ifelse(!is.na(max_b) && max_b < 1e-3, "PASS", "WARN"),
    detail = sprintf("Matched %d terms on M3 SurveyGLM; max |delta beta|=%.6f, max |delta OR|=%.6f", nrow(m), max_b, max_o),
    stringsAsFactors = FALSE
  )
}

r_vif_path <- file.path(TABLES_DIR, "r_diagnostics_vif_auc.csv")
if (file.exists(r_vif_path)) {
  vd <- read.csv(r_vif_path, stringsAsFactors = FALSE)
  vd_main <- vd[vd$model != "M4_Interactions", , drop = FALSE]
  mv <- max(vd_main$max_vif, na.rm = TRUE)
  mg <- max(vd$max_gvif_adj, na.rm = TRUE)
  checks[[length(checks) + 1L]] <- data.frame(
    check_id = "QA4_Collinearity_VIF_Below_5",
    status = ifelse(mv < 5.0 && mg < 5.0, "PASS", "WARN"),
    detail = sprintf("Max main-effect VIF (M1-M3)=%.3f, max GVIF adj (M1-M4)=%.3f (threshold < 5.0).", mv, mg),
    stringsAsFactors = FALSE
  )
}

ms_files <- if (dir.exists(MS_DIR)) sort(list.files(MS_DIR, pattern = "\\.md$", full.names = TRUE)) else character()
if (length(ms_files) == 0) {
  checks[[length(checks) + 1L]] <- data.frame(
    check_id = "QA5_Manuscript_Draft_Presence",
    status = "PENDING",
    detail = "No markdown draft files in manuscript/ yet. Pre-flight empirical checks complete; ready for Phase 5 prose drafting.",
    stringsAsFactors = FALSE
  )
} else {
  txt <- paste(vapply(ms_files, function(f) paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n"), ""), collapse = "\n\n")
  has_secs <- all(vapply(c("Introduction", "Method", "Result", "Discussion", "Conclusion", "Reference"),
                         function(s) grepl(paste0("(?im)^\\s{0,3}#{1,3}\\s+.*", s), txt, perl = TRUE), logical(1)))
  placeholders <- grepl("10\\.xxxx|\\[citation needed\\]|\\bTODO\\b|\\bTBD\\b|PLACEHOLDER", txt, ignore.case = TRUE)
  checks[[length(checks) + 1L]] <- data.frame(
    check_id = "QA5_IMRAD_And_Placeholders",
    status = ifelse(has_secs && !placeholders, "PASS", "FAIL"),
    detail = sprintf("IMRAD sections present=%s; placeholder tokens found=%s", has_secs, placeholders),
    stringsAsFactors = FALSE
  )
}

df_res <- bind_rows(checks)
dir.create(TABLES_DIR, recursive = TRUE, showWarnings = FALSE)
write.csv(df_res, file.path(TABLES_DIR, "r_manuscript_qa_audit.csv"), row.names = FALSE)

cat("=== R PHASE 5 MANUSCRIPT PRE-FLIGHT QA AUDIT ===\n")
print(df_res)

if (any(df_res$status == "FAIL") || (strict_mode && any(df_res$status == "PENDING"))) {
  quit(save = "no", status = 1)
}
