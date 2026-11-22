# ==============================================================================
# Fase 1 (R Side-by-Side): Independent Verification Suite
# Memeriksa paritas SQLite vs CSV, integritas FK, normalisasi bobot, & ringkasan
# ==============================================================================
# Jalankan:
#   Rscript phases/fase_01_data_engineering/r/02_verify_master_db.R
#   Rscript phases/fase_01_data_engineering/r/02_verify_master_db.R --data-dir="data"

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(data.table)
})

find_repo_root <- function(start_dir = getwd()) {
  cur <- normalizePath(start_dir, winslash = "/", mustWork = FALSE)
  for (i in 1:8) {
    if (file.exists(file.path(cur, "config", "master_wilayah.json"))) return(cur)
    parent <- dirname(cur)
    if (identical(parent, cur)) break
    cur <- parent
  }
  stop("Root repositori tidak ditemukan.")
}

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  f <- grep("^--file=", args, value = TRUE)
  if (length(f) > 0) dirname(normalizePath(sub("^--file=", "", f[1]), winslash = "/")) else getwd()
}

REPO_DIR <- find_repo_root(get_script_dir())
cli_args <- commandArgs(trailingOnly = TRUE)
data_arg <- grep("^--data-dir=", cli_args, value = TRUE)
DATA_DIR <- if (length(data_arg) > 0) sub("^--data-dir=", "", data_arg[1]) else file.path(REPO_DIR, "data")
SQLITE_PATH <- file.path(DATA_DIR, "master_j2_t1_digital_learning.sqlite")
stopifnot(file.exists(SQLITE_PATH))

con <- dbConnect(RSQLite::SQLite(), SQLITE_PATH)
tables <- sort(dbListTables(con))
expected <- sort(c("agg_kabkota_wave_summary", "dim_gelombang", "dim_wilayah", "fact_household_context", "fact_secondary_students", "qa_audit_log"))
stopifnot(identical(tables, expected))

df_stu_sql <- dbReadTable(con, "fact_secondary_students")
df_hh_sql  <- dbReadTable(con, "fact_household_context")
df_agg_sql <- dbReadTable(con, "agg_kabkota_wave_summary")
qa_log     <- dbReadTable(con, "qa_audit_log")

df_stu_csv <- fread(file.path(DATA_DIR, "fact_secondary_students.csv"), showProgress = FALSE)
df_hh_csv  <- fread(file.path(DATA_DIR, "fact_household_context.csv.gz"), showProgress = FALSE)
df_agg_csv <- fread(file.path(DATA_DIR, "agg_kabkota_wave_summary.csv"), showProgress = FALSE)

stopifnot(
  nrow(df_stu_sql) == nrow(df_stu_csv),
  nrow(df_hh_sql) == nrow(df_hh_csv),
  nrow(df_agg_sql) == nrow(df_agg_csv),
  nrow(df_agg_sql) == 108L,
  all(qa_log$status == "PASS")
)

n_orphans <- dbGetQuery(con, "SELECT COUNT(*) AS n FROM fact_secondary_students s LEFT JOIN fact_household_context h ON s.hh_uid = h.hh_uid WHERE h.hh_uid IS NULL")$n
n_bad_wil <- dbGetQuery(con, "SELECT COUNT(*) AS n FROM fact_secondary_students s LEFT JOIN dim_wilayah w ON s.kode_bps = w.kode_bps WHERE w.kode_bps IS NULL")$n
stopifnot(n_orphans == 0L, n_bad_wil == 0L)

kab_dev <- df_stu_sql %>%
  group_by(tahun, kode_bps) %>%
  summarise(m = mean(weind_norm_kab), .groups = "drop") %>%
  summarise(max_dev = max(abs(m - 1.0))) %>%
  pull(max_dev)
stopifnot(kab_dev < 1e-6)

track_a <- dbGetQuery(con, "SELECT tahun, school_tier, COUNT(*) AS n, ROUND(SUM(weind * online_learning)/SUM(weind)*100.0, 2) AS ol_pct FROM fact_secondary_students WHERE is_formal_secondary = 1 GROUP BY tahun, school_tier ORDER BY tahun, school_tier")
track_b <- dbGetQuery(con, "SELECT tahun, school_sector, school_tier, COUNT(*) AS n, ROUND(SUM(weind * online_learning)/SUM(weind)*100.0, 2) AS ol_pct, ROUND(SUM(weind * ict_literacy)/SUM(weind)*100.0, 2) AS ict_pct FROM fact_secondary_students WHERE is_formal_secondary = 1 AND tahun IN (2022, 2023) GROUP BY tahun, school_sector, school_tier ORDER BY tahun, school_tier, school_sector")
dbDisconnect(con)

cat("R VERIFY: ALL ASSERTIONS PASSED!\n\n=== TRACK A (R) ===\n")
print(track_a)
cat("\n=== TRACK B (R) ===\n")
print(track_b)
