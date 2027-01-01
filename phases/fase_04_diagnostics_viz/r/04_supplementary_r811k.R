# ==============================================================================
# Supplementary Mechanism Check (R Side-by-Side): R811_K Digital Content Creation
# Links R811_K from raw SUSENAS 2022-2023 KOR Individu PART1 onto Track B formal
# (N = 14,063) and computes survey-weighted TSL prevalence + M3 survey::svyglm OR.
# ==============================================================================

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(readr)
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
env_lines <- readLines(file.path(REPO_ROOT, ".env"), warn = FALSE)
susenas_line <- grep("^SUSENAS_ROOT=", env_lines, value = TRUE)[1]
SUSENAS_ROOT <- trimws(gsub('^"|"$', "", sub("^SUSENAS_ROOT=", "", susenas_line)))

db_path <- file.path(REPO_ROOT, "data", "master_j2_t1_digital_learning.sqlite")
con <- dbConnect(SQLite(), db_path)
df <- dbGetQuery(con, "SELECT * FROM fact_secondary_students WHERE in_track_b_formal = 1")
dbDisconnect(con)

r811k_list <- lapply(c(2022, 2023), function(yr) {
  p <- file.path(SUSENAS_ROOT, as.character(yr), "csv", "KOR",
                 paste0(yr, " Maret JABAR - SUSENAS KOR INDIVIDU PART1.csv"))
  raw <- read_csv(p, col_types = cols_only(
    URUT = col_character(), R401 = col_character(),
    R808 = col_character(), R811_K = col_character()
  ), show_col_types = FALSE)
  tibble(
    student_uid = paste0(yr, "_", trimws(raw$URUT), "_", trimws(raw$R401)),
    digital_content_creation = as.integer(toupper(trimws(coalesce(raw$R811_K, ""))) == "K")
  )
})
r811k_df <- bind_rows(r811k_list)

merged <- df %>% left_join(r811k_df, by = "student_uid")
stopifnot(nrow(merged) == 14063L, sum(is.na(merged$digital_content_creation)) == 0L)

merged <- merged %>%
  mutate(
    age_c = age - 15,
    hh_size_c = hh_size - 4,
    y2023 = as.integer(tahun == 2023),
    school_tier = relevel(factor(school_tier), ref = "Junior_Secondary"),
    school_sector = relevel(factor(school_sector), ref = "Negeri"),
    device_tier = relevel(factor(device_tier), ref = "HP_Only"),
    exp_quintile_f = relevel(factor(exp_quintile), ref = "1"),
    krt_edu_cat = relevel(factor(krt_edu_cat), ref = "Primary_SD"),
    tipe_wilayah = relevel(factor(tipe_wilayah), ref = "KABUPATEN")
  )

des <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = merged, nest = TRUE)

rows <- list()
for (yr in c(2022, 2023)) {
  sub_d <- subset(des, tahun == yr)
  m <- svymean(~digital_content_creation, sub_d)
  ci <- confint(m)
  rows[[length(rows) + 1L]] <- tibble(
    section = "prevalence_wave", tahun = as.character(yr), group = "All_Formal_Secondary",
    n = sum(merged$tahun == yr),
    est_pct = round(as.numeric(coef(m)) * 100, 2),
    se_pct = round(as.numeric(SE(m)) * 100, 2),
    ci_low = round(ci[1, 1] * 100, 2),
    ci_high = round(ci[1, 2] * 100, 2),
    p_value = NA_real_,
    note = "R survey::svymean TSL prevalence of R811_K"
  )
  for (dt in c("PC_Laptop_Tablet", "HP_Only", "None")) {
    sd2 <- subset(des, tahun == yr & device_tier == dt)
    n_dt <- sum(merged$tahun == yr & merged$device_tier == dt)
    m2 <- svymean(~digital_content_creation, sd2)
    ci2 <- confint(m2)
    rows[[length(rows) + 1L]] <- tibble(
      section = "prevalence_wave_device", tahun = as.character(yr), group = dt,
      n = n_dt,
      est_pct = round(as.numeric(coef(m2)) * 100, 2),
      se_pct = round(as.numeric(SE(m2)) * 100, 2),
      ci_low = round(ci2[1, 1] * 100, 2),
      ci_high = round(ci2[1, 2] * 100, 2),
      p_value = NA_real_,
      note = "R survey::svymean TSL prevalence of R811_K by device_tier"
    )
  }
}

fml <- digital_content_creation ~ age_c + female + school_tier + school_sector +
  has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f +
  krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2023
fit <- svyglm(fml, design = des, family = quasibinomial())
sm <- summary(fit)$coefficients
for (trm in rownames(sm)) {
  b <- sm[trm, 1]; se <- sm[trm, 2]; p <- sm[trm, 4]
  rows[[length(rows) + 1L]] <- tibble(
    section = "m3_svyglm_or", tahun = "2022-2023", group = trm,
    n = nrow(merged),
    est_pct = round(exp(b), 6),
    se_pct = round(se, 6),
    ci_low = round(exp(b - 1.96 * se), 6),
    ci_high = round(exp(b + 1.96 * se), 6),
    p_value = p,
    note = sprintf("beta=%.6f; survey::svyglm M3 OR (est_pct=OR, se_pct=SE_beta)", b)
  )
}

out_df <- bind_rows(rows)
out_path <- file.path(REPO_ROOT, "tables", "r_supplementary_r811k_content_creation.csv")
write_csv(out_df, out_path)
cat(sprintf("Saved: %s (N=%d, rows=%d)\n", out_path, nrow(merged), nrow(out_df)))
print(out_df %>% filter(section %in% c("prevalence_wave", "prevalence_wave_device")) %>% select(tahun, group, n, est_pct, se_pct))
print(out_df %>% filter(section == "m3_svyglm_or", grepl("PC_Laptop_Tablet|None|internet_at_home|y2023|Senior_Vocational|Swasta", group)) %>% select(group, est_pct, ci_low, ci_high, p_value))
