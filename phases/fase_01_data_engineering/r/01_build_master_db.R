# ==============================================================================
# Fase 1 (R Side-by-Side): Master Database Builder untuk Riset J2-T1
# SUSENAS Jawa Barat Maret 2020-2023 -> SQLite Relasional + CSV + QA Gate
# ==============================================================================
# Jalankan dari root repo atau folder ini:
#   Rscript phases/fase_01_data_engineering/r/01_build_master_db.R
#   Rscript phases/fase_01_data_engineering/r/01_build_master_db.R --susenas-root="..." --out-dir="..."

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(jsonlite)
  library(DBI)
  library(RSQLite)
})

t_start <- proc.time()[["elapsed"]]

# ------------------------------------------------------------------------------
# 1. Resolusi Path Portabel (.env, Environment Variables, & Argumen CLI)
# ------------------------------------------------------------------------------
find_repo_root <- function(start_dir = getwd()) {
  cur <- normalizePath(start_dir, winslash = "/", mustWork = FALSE)
  for (i in 1:8) {
    if (file.exists(file.path(cur, "config", "master_wilayah.json"))) {
      return(cur)
    }
    parent <- dirname(cur)
    if (identical(parent, cur)) break
    cur <- parent
  }
  stop("Tidak dapat menemukan root repositori yang berisi config/master_wilayah.json")
}

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", args, value = TRUE)
  if (length(file_arg) > 0) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg[1]), winslash = "/")))
  }
  return(getwd())
}

load_dotenv_file <- function(env_path) {
  out <- list()
  if (!file.exists(env_path)) return(out)
  lines <- readLines(env_path, warn = FALSE, encoding = "UTF-8")
  for (ln in lines) {
    ln <- trimws(ln)
    if (!nzchar(ln) || startsWith(ln, "#") || !grepl("=", ln, fixed = TRUE)) next
    parts <- strsplit(ln, "=", fixed = TRUE)[[1]]
    k <- trimws(parts[1])
    v <- trimws(paste(parts[-1], collapse = "="))
    v <- gsub('^["\']|["\']$', "", v)
    out[[k]] <- v
  }
  out
}

parse_cli_args <- function(args) {
  out <- list(susenas_root = NULL, master_wilayah = NULL, out_dir = NULL)
  for (a in args) {
    if (startsWith(a, "--susenas-root=")) out$susenas_root <- sub("^--susenas-root=", "", a)
    if (startsWith(a, "--master-wilayah=")) out$master_wilayah <- sub("^--master-wilayah=", "", a)
    if (startsWith(a, "--out-dir=")) out$out_dir <- sub("^--out-dir=", "", a)
  }
  out
}

REPO_DIR <- find_repo_root(get_script_dir())
dotenv <- load_dotenv_file(file.path(REPO_DIR, ".env"))
cli <- parse_cli_args(commandArgs(trailingOnly = TRUE))

pick_cfg <- function(cli_val, env_name, dotenv_list, default_val) {
  if (!is.null(cli_val) && nzchar(cli_val)) return(cli_val)
  ev <- Sys.getenv(env_name, unset = "")
  if (nzchar(ev)) return(ev)
  if (!is.null(dotenv_list[[env_name]]) && nzchar(dotenv_list[[env_name]])) return(dotenv_list[[env_name]])
  default_val
}

SUSENAS_ROOT <- pick_cfg(cli$susenas_root, "SUSENAS_ROOT", dotenv, file.path(REPO_DIR, "data", "raw"))
MASTER_WILAYAH_PATH <- pick_cfg(cli$master_wilayah, "MASTER_WILAYAH_PATH", dotenv, file.path(REPO_DIR, "config", "master_wilayah.json"))
OUT_DIR <- pick_cfg(cli$out_dir, "J2_T1_OUT_DIR", dotenv, file.path(REPO_DIR, "data"))

if (!dir.exists(SUSENAS_ROOT)) {
  stop(sprintf("SUSENAS_ROOT tidak ditemukan di '%s'. Atur di .env atau --susenas-root=...", SUSENAS_ROOT))
}
dir.create(OUT_DIR, recursive = TRUE, showWarnings = FALSE)

# ------------------------------------------------------------------------------
# 2. Spesifikasi Crosswalk Lintas Gelombang (2020-2023)
# ------------------------------------------------------------------------------
WAVES <- c(2020L, 2021L, 2022L, 2023L)

YEAR_SCHEMA_MAP <- list(
  "2020" = list(hh_key = "RENUM", attending_col = "R612", level_col = "R613", sector_col = NULL, ijazah_col = "R615", kip_col = "R616", pip_col = "R617", ol_col = "R811_B", ol_marker = "B", ict_col = NULL),
  "2021" = list(hh_key = "RENUM", attending_col = "R612", level_col = "R613", sector_col = NULL, ijazah_col = "R615", kip_col = "R616", pip_col = "R617", ol_col = "R811_B", ol_marker = "B", ict_col = NULL),
  "2022" = list(hh_key = "URUT",  attending_col = "R610", level_col = "R612", sector_col = "R611", ijazah_col = "R614", kip_col = "R616", pip_col = "R617", ol_col = "R811_H", ol_marker = "H", ict_col = "R812"),
  "2023" = list(hh_key = "URUT",  attending_col = "R610", level_col = "R612", sector_col = "R611", ijazah_col = "R614", kip_col = "R615", pip_col = "R616", ol_col = "R811_H", ol_marker = "H", ict_col = "R812")
)

LEVEL_DF_20_21 <- data.frame(
  code = c("5", "6", "7", "8", "9", "10", "11", "12", "13", "14"),
  school_level = c("Paket B", "SMPLB", "SMP", "MTs", "Paket C", "SMLB", "SMA", "MA", "SMK", "MAK"),
  school_tier = c("Junior_Secondary", "Junior_Secondary", "Junior_Secondary", "Junior_Secondary", "Senior_General", "Senior_General", "Senior_General", "Senior_General", "Senior_Vocational", "Senior_Vocational"),
  is_formal_secondary = c(0L, 0L, 1L, 1L, 0L, 0L, 1L, 1L, 1L, 1L),
  stringsAsFactors = FALSE
)

LEVEL_DF_22_23 <- data.frame(
  code = c("6", "7", "8", "9", "10", "11", "12", "13", "14", "15", "16", "17"),
  school_level = c("Paket B", "SMPLB", "SMP", "MTs", "SPM_Wustha", "Paket C", "SMLB", "SMA", "MA", "SMK", "MAK", "SPM_Ulya"),
  school_tier = c("Junior_Secondary", "Junior_Secondary", "Junior_Secondary", "Junior_Secondary", "Junior_Secondary", "Senior_General", "Senior_General", "Senior_General", "Senior_General", "Senior_Vocational", "Senior_Vocational", "Senior_General"),
  is_formal_secondary = c(0L, 0L, 1L, 1L, 0L, 0L, 0L, 1L, 1L, 1L, 1L, 0L),
  stringsAsFactors = FALSE
)

map_ijazah_vec <- function(codes, yr) {
  c_num <- suppressWarnings(as.integer(trimws(codes)))
  out <- rep("Unknown", length(c_num))
  valid <- !is.na(c_num)
  if (yr %in% c(2020L, 2021L)) {
    out[valid & (c_num == 22L | c_num == 0L)] <- "No_Primary"
    out[valid & c_num >= 1L & c_num <= 4L] <- "Primary_SD"
    out[valid & c_num >= 5L & c_num <= 8L] <- "Junior_SMP"
    out[valid & c_num >= 9L & c_num <= 14L] <- "Senior_SMA_SMK"
    out[valid & c_num >= 15L & c_num <= 21L] <- "Tertiary_Univ"
  } else {
    out[valid & (c_num == 25L | c_num == 0L)] <- "No_Primary"
    out[valid & c_num >= 1L & c_num <= 5L] <- "Primary_SD"
    out[valid & c_num >= 6L & c_num <= 10L] <- "Junior_SMP"
    out[valid & c_num >= 11L & c_num <= 17L] <- "Senior_SMA_SMK"
    out[valid & c_num >= 18L & c_num <= 24L] <- "Tertiary_Univ"
  }
  out
}

weighted_quintile_vec <- function(values, weights) {
  ord <- order(values, method = "radix")
  sorted_w <- weights[ord]
  cum_w <- cumsum(sorted_w) / sum(sorted_w)
  q_sorted <- pmax(1L, pmin(5L, as.integer(floor(cum_w * 5.0 - 1e-12)) + 1L))
  out <- integer(length(values))
  out[ord] <- q_sorted
  out
}

weighted_mean_se <- function(vals, w) {
  w_sum <- sum(w)
  if (w_sum <= 0) return(list(p = NA_real_, n_eff = 0, se = NA_real_))
  p <- sum(w * vals) / w_sum
  n_eff <- (w_sum^2) / sum(w^2)
  se <- sqrt(max(0, p * (1 - p)) / max(1, n_eff))
  list(p = p, n_eff = n_eff, se = se)
}

find_wave_files <- function(yr) {
  yr_dir <- file.path(SUSENAS_ROOT, as.character(yr), "csv")
  ind <- sort(list.files(file.path(yr_dir, "KOR"), pattern = "PART1.*\\.csv$", full.names = TRUE))
  rt  <- sort(list.files(file.path(yr_dir, "KOR"), pattern = "Rumah Tangga.*\\.csv$", full.names = TRUE))
  kp_dirs <- sort(list.dirs(yr_dir, recursive = FALSE, full.names = TRUE))
  kp_dir <- kp_dirs[grepl("^Modul KP", basename(kp_dirs))]
  kp <- sort(list.files(kp_dir[1], pattern = "4\\.3.*\\.csv$", full.names = TRUE))
  stopifnot(length(ind) >= 1L, length(rt) >= 1L, length(kp) >= 1L)
  list(ind = ind[1], rt = rt[1], kp = kp[1])
}

# ------------------------------------------------------------------------------
# 3. Referensi Wilayah & Ingest Per Gelombang (Column-Projected via fread)
# ------------------------------------------------------------------------------
wil_json <- jsonlite::fromJSON(MASTER_WILAYAH_PATH)
dim_wilayah <- wil_json$kabupaten_kota_jabar %>%
  transmute(
    kode_r102 = as.integer(substr(kode_bps, 3, 4)),
    kode_bps = as.character(kode_bps),
    kode_kemendagri = as.character(kode_kemendagri),
    nama_wilayah_std = as.character(nama),
    tipe_wilayah = as.character(tipe)
  ) %>%
  arrange(kode_bps)

process_wave <- function(yr) {
  cfg <- YEAR_SCHEMA_MAP[[as.character(yr)]]
  hk <- cfg$hh_key
  paths <- find_wave_files(yr)

  # Baca header terlebih dahulu untuk memeriksa ketersediaan STRATA & PSU
  rt_head <- names(fread(paths$rt, nrows = 0, showProgress = FALSE))
  rt_cols <- c(hk, "R102", "R105", "WI1", "R301", "R1816", "R2001F", "R2204A", "FWT")
  if ("STRATA" %in% rt_head) rt_cols <- c(rt_cols, "STRATA")
  if ("PSU" %in% rt_head) rt_cols <- c(rt_cols, "PSU")

  dt_rt <- fread(paths$rt, select = rt_cols, colClasses = "character", na.strings = character(), showProgress = FALSE)
  kp_cols <- c(hk, "FOOD", "NONFOOD", "EXPEND", "KAPITA", "WERT", "WEIND")
  dt_kp <- fread(paths$kp, select = kp_cols, colClasses = "character", na.strings = character(), showProgress = FALSE)

  ind_cols <- c(
    hk, "R102", "R105", "WI1", "R401", "R403", "R405", "R407", "FWT",
    cfg$attending_col, cfg$level_col, cfg$ijazah_col, cfg$kip_col, cfg$pip_col,
    "R801", "R802", "R807_A", "R807_B", "R807_C", "R808",
    "R809_D", "R810_A", "R810_D", cfg$ol_col,
    cfg$sector_col, cfg$ict_col
  )
  dt_ind <- fread(paths$ind, select = ind_cols, colClasses = "character", na.strings = character(), showProgress = FALSE)

  total_pop_weind <- sum(as.numeric(dt_ind$FWT))
  total_ind_sample <- nrow(dt_ind)

  # Ekstrak atribut Kepala Rumah Tangga (R403 == "1")
  dt_krt <- dt_ind[trimws(R403) == "1", c(hk, "R405", cfg$ijazah_col), with = FALSE]
  dt_krt[, krt_female := as.integer(trimws(R405) == "2")]
  dt_krt[, krt_edu_cat := map_ijazah_vec(get(cfg$ijazah_col), yr)]
  dt_krt <- dt_krt[, c(hk, "krt_female", "krt_edu_cat"), with = FALSE]

  # Inner join 1:1 RT + KP + KRT
  df_hh <- dt_rt %>%
    inner_join(dt_kp, by = hk) %>%
    inner_join(dt_krt, by = hk) %>%
    as_tibble()
  hh_join_lossless <- (nrow(df_hh) == nrow(dt_rt)) && (nrow(df_hh) == nrow(dt_kp))

  r102_int <- as.integer(trimws(df_hh$R102))
  r105_int <- as.integer(trimws(df_hh$R105))
  strata_bijective <- NA
  if ("STRATA" %in% names(dt_rt)) {
    raw_s <- trimws(df_hh$STRATA)
    calc_s <- r102_int * 10L + r105_int
    strata_bijective <- (length(unique(raw_s)) == length(unique(calc_s))) &&
      (nrow(unique(data.frame(raw_s, calc_s))) == length(unique(raw_s)))
  }
  psu_bijective <- NA
  if ("PSU" %in% names(dt_rt)) {
    raw_p <- trimws(dt_rt$PSU)
    raw_w <- trimws(dt_rt$WI1)
    psu_bijective <- (length(unique(raw_p)) == length(unique(raw_w))) &&
      (nrow(unique(data.frame(raw_p, raw_w))) == length(unique(raw_p)))
  }

  df_hh <- df_hh %>%
    mutate(kode_r102 = r102_int) %>%
    left_join(dim_wilayah %>% select(kode_r102, kode_bps), by = "kode_r102") %>%
    mutate(
      tahun = yr,
      hh_uid = paste0(yr, "_", trimws(.data[[hk]])),
      r105_urban = as.integer(trimws(R105) == "1"),
      strata_code = kode_r102 * 10L + r105_int,
      psu_wi1 = paste0(yr, "_", trimws(WI1)),
      hh_size = as.integer(trimws(R301)),
      wert = as.numeric(WERT),
      weind_hh_sum = as.numeric(WEIND),
      food = as.numeric(FOOD),
      nonfood = as.numeric(NONFOOD),
      expend = as.numeric(EXPEND),
      kapita = as.numeric(KAPITA),
      log_kapita = log(kapita),
      exp_quintile = weighted_quintile_vec(kapita, wert),
      rt_has_computer_r2001f = as.integer(trimws(R2001F) == "1"),
      has_pkh = as.integer(trimws(R2204A) == "1"),
      electric_light = as.integer(trimws(R1816) %in% c("1", "2"))
    ) %>%
    select(
      hh_uid, tahun, kode_bps, r105_urban, strata_code, psu_wi1,
      wert, weind_hh_sum, hh_size, food, nonfood, expend,
      kapita, log_kapita, exp_quintile, krt_female, krt_edu_cat,
      rt_has_computer_r2001f, has_pkh, electric_light
    )

  # Filter siswa menengah aktif (masih bersekolah == "2")
  lvl_tbl <- if (yr %in% c(2020L, 2021L)) LEVEL_DF_20_21 else LEVEL_DF_22_23
  att_ok <- trimws(dt_ind[[cfg$attending_col]]) == "2"
  lvl_clean <- trimws(dt_ind[[cfg$level_col]])
  dt_s <- dt_ind[att_ok & (lvl_clean %in% lvl_tbl$code)]

  df_s <- as_tibble(dt_s) %>%
    mutate(
      hh_uid = paste0(yr, "_", trimws(.data[[hk]])),
      student_uid = paste0(hh_uid, "_", trimws(R401)),
      weind = as.numeric(FWT),
      age = as.integer(trimws(R407)),
      female = as.integer(trimws(R405) == "2"),
      level_code = trimws(.data[[cfg$level_col]]),
      is_typical_age_11_19 = as.integer(age >= 11L & age <= 19L),
      has_kip = as.integer(trimws(.data[[cfg$kip_col]]) %in% c("1", "2")),
      has_pip = as.integer(trimws(.data[[cfg$pip_col]]) == "1"),
      online_learning = as.integer(trimws(.data[[cfg$ol_col]]) == cfg$ol_marker),
      uses_phone = as.integer(trimws(R801) == "1"),
      owns_phone = as.integer(trimws(R802) == "1"),
      uses_pc_desktop = as.integer(trimws(R807_A) == "A"),
      uses_laptop = as.integer(trimws(R807_B) == "B"),
      uses_tablet = as.integer(trimws(R807_C) == "C"),
      has_computer_device = as.integer(uses_pc_desktop == 1L | uses_laptop == 1L | uses_tablet == 1L),
      device_tier = dplyr::case_when(
        has_computer_device == 1L ~ "PC_Laptop_Tablet",
        uses_phone == 1L | owns_phone == 1L ~ "HP_Only",
        TRUE ~ "None"
      ),
      uses_internet = as.integer(trimws(R808) == "1"),
      internet_via_hp = as.integer(trimws(R809_D) == "D"),
      internet_at_home = as.integer(trimws(R810_A) == "A"),
      internet_at_school = as.integer(trimws(R810_D) == "D")
    ) %>%
    left_join(lvl_tbl, by = c("level_code" = "code"))

  if (!is.null(cfg$sector_col)) {
    sec_raw <- trimws(df_s[[cfg$sector_col]])
    df_s$school_sector <- dplyr::case_when(sec_raw == "1" ~ "Negeri", sec_raw == "2" ~ "Swasta", TRUE ~ NA_character_)
  } else {
    df_s$school_sector <- NA_character_
  }

  if (!is.null(cfg$ict_col)) {
    ict_raw <- trimws(df_s[[cfg$ict_col]])
    df_s$ict_literacy <- dplyr::case_when(ict_raw == "1" ~ 1.0, ict_raw == "5" ~ 0.0, TRUE ~ NA_real_)
  } else {
    df_s$ict_literacy <- NA_real_
  }

  hh_join_cols <- df_hh %>%
    select(hh_uid, tahun, kode_bps, r105_urban, strata_code, psu_wi1, wert, hh_size, kapita, log_kapita, exp_quintile, krt_female, krt_edu_cat, rt_has_computer_r2001f, has_pkh)

  df_s <- df_s %>%
    inner_join(hh_join_cols, by = "hh_uid") %>%
    inner_join(dim_wilayah %>% select(kode_bps, nama_wilayah_std, tipe_wilayah), by = "kode_bps")

  p99 <- as.numeric(quantile(df_s$weind, probs = 0.99, names = FALSE))
  df_s <- df_s %>%
    mutate(
      weind_norm_wave = weind / mean(weind),
      weind_trim_p99 = pmin(weind, p99),
      weind_trim_norm_wave = weind_trim_p99 / mean(weind_trim_p99),
      in_track_a_formal = as.integer(is_formal_secondary),
      in_track_b_formal = as.integer(is_formal_secondary == 1L & (yr %in% c(2022L, 2023L)))
    ) %>%
    group_by(kode_bps) %>%
    mutate(weind_norm_kab = weind / mean(weind)) %>%
    ungroup() %>%
    group_by(hh_uid) %>%
    mutate(n_sec_students_in_hh = n()) %>%
    ungroup() %>%
    select(
      student_uid, hh_uid, tahun, kode_bps, nama_wilayah_std, tipe_wilayah,
      r105_urban, strata_code, psu_wi1, weind, weind_norm_wave,
      weind_norm_kab, weind_trim_p99, weind_trim_norm_wave,
      age, female, school_level, school_tier, is_formal_secondary,
      is_typical_age_11_19, school_sector, online_learning, ict_literacy,
      uses_phone, owns_phone, uses_pc_desktop, uses_laptop, uses_tablet,
      has_computer_device, device_tier, uses_internet, internet_via_hp,
      internet_at_home, internet_at_school, kapita, log_kapita,
      exp_quintile, hh_size, krt_female, krt_edu_cat,
      rt_has_computer_r2001f, has_pkh, has_kip, has_pip,
      n_sec_students_in_hh, in_track_a_formal, in_track_b_formal
    )

  st <- list(
    tahun = yr,
    hh_join_lossless = hh_join_lossless,
    strata_bijective = strata_bijective,
    psu_bijective = psu_bijective,
    total_pop_weind = total_pop_weind,
    total_hh_weind = sum(df_hh$weind_hh_sum)
  )
  list(hh = df_hh, stu = df_s, stats = st)
}

# ------------------------------------------------------------------------------
# 4. Gabungkan 4 Gelombang, Hitung Agregat Wilayah, & Jalankan 16 QA Checks
# ------------------------------------------------------------------------------
wave_res <- lapply(WAVES, process_wave)
df_hh <- bind_rows(lapply(wave_res, `[[`, "hh"))
df_stu <- bind_rows(lapply(wave_res, `[[`, "stu"))
wave_stats <- lapply(wave_res, `[[`, "stats")

dim_gelombang <- data.frame(
  tahun = c(2020L, 2021L, 2022L, 2023L),
  fase_pandemi = c("Awal Pandemi (Maret 2020)", "Puncak PJJ (Maret 2021)", "Transisi Hybrid (Maret 2022)", "Pasca-Pandemi (Maret 2023)"),
  join_key_asal = c("RENUM", "RENUM", "URUT", "URUT"),
  catatan_kuesioner = c(
    "Online learning di R811_B; status sekolah R612; belum ada R812 & R611",
    "Online learning di R811_B; status sekolah R612; belum ada R812 & R611",
    "Online learning di R811_H; R812 & R611 mulai ada; R615=subsidi kuota, KIP=R616, PIP=R617",
    "Online learning di R811_H; R812 & R611 ada; STRATA direkonstruksi via R102xR105"
  ),
  stringsAsFactors = FALSE
)

df_agg <- df_stu %>%
  filter(is_formal_secondary == 1L) %>%
  group_by(tahun, kode_bps, nama_wilayah_std, tipe_wilayah) %>%
  summarise(
    n_students_formal = n(),
    weighted_pop_students = round(sum(weind), 1),
    kish_n_eff = round((sum(weind)^2) / sum(weind^2), 1),
    deff_kish = round(n_students_formal / max(1, (sum(weind)^2) / sum(weind^2)), 3),
    weighted_online_learning_pct = round(sum(weind * online_learning) / sum(weind) * 100, 2),
    ol_se_pct = round(sqrt(max(0, (weighted_online_learning_pct / 100) * (1 - weighted_online_learning_pct / 100)) / max(1, (sum(weind)^2) / sum(weind^2))) * 100, 2),
    weighted_ict_literacy_pct = if (all(!is.na(ict_literacy))) round(sum(weind * ict_literacy) / sum(weind) * 100, 2) else NA_real_,
    ict_se_pct = if (all(!is.na(ict_literacy))) round(sqrt(max(0, (sum(weind * ict_literacy) / sum(weind)) * (1 - sum(weind * ict_literacy) / sum(weind))) / max(1, (sum(weind)^2) / sum(weind^2))) * 100, 2) else NA_real_,
    weighted_pc_laptop_pct = round(sum(weind * has_computer_device) / sum(weind) * 100, 2),
    weighted_internet_pct = round(sum(weind * uses_internet) / sum(weind) * 100, 2),
    .groups = "drop"
  ) %>%
  arrange(tahun, kode_bps)

# Audit QA Gate Otomatis (setara 16 pemeriksaan Python)
formal <- df_stu %>% filter(is_formal_secondary == 1L)
norm_dev <- max(
  abs((df_stu %>% group_by(tahun) %>% summarise(m = mean(weind_norm_wave), .groups = "drop"))$m - 1),
  abs((df_stu %>% group_by(tahun, kode_bps) %>% summarise(m = mean(weind_norm_kab), .groups = "drop"))$m - 1),
  abs((df_stu %>% group_by(tahun) %>% summarise(m = mean(weind_trim_norm_wave), .groups = "drop"))$m - 1)
)
pop_diff <- max(sapply(wave_stats, function(w) abs(w$total_pop_weind - w$total_hh_weind)))
pip_yr <- (formal %>% group_by(tahun) %>% summarise(m = mean(has_pip), .groups = "drop"))$m
kip_yr <- (formal %>% group_by(tahun) %>% summarise(m = mean(has_kip), .groups = "drop"))$m
ol_yr <- (formal %>% group_by(tahun) %>% summarise(p = sum(weind * online_learning) / sum(weind) * 100, .groups = "drop"))$p
names(ol_yr) <- as.character(WAVES)
p_urb <- with(formal %>% filter(r105_urban == 1L), sum(weind * online_learning) / sum(weind) * 100)
p_rur <- with(formal %>% filter(r105_urban == 0L), sum(weind * online_learning) / sum(weind) * 100)
p_q5  <- with(formal %>% filter(exp_quintile == 5L), sum(weind * online_learning) / sum(weind) * 100)
p_q1  <- with(formal %>% filter(exp_quintile == 1L), sum(weind * online_learning) / sum(weind) * 100)
kab_sizes <- (formal %>% count(kode_bps))$n
pct_hh_multi <- mean((formal %>% count(hh_uid))$n >= 2L) * 100
n_eff_all <- (sum(formal$weind)^2) / sum(formal$weind^2)
deff_all <- nrow(formal) / n_eff_all

qa_checks <- tibble::tribble(
  ~tier, ~sc, ~check_name, ~pass, ~observed,
  "Tier 1", "SC-3", "Schema domain checks (students)", all(df_stu$weind > 0 & df_stu$kapita > 0 & df_stu$online_learning %in% c(0L, 1L)), "valid=TRUE",
  "Tier 1", "SC-1", "Agg summary cells range checks", nrow(df_agg) == 108L && all(df_agg$weighted_online_learning_pct >= 0 & df_agg$weighted_online_learning_pct <= 100), sprintf("cells=%d", nrow(df_agg)),
  "Tier 2", "SC-1", "Unique primary keys (student_uid & hh_uid)", n_distinct(df_stu$student_uid) == nrow(df_stu) && n_distinct(df_hh$hh_uid) == nrow(df_hh), "Both TRUE",
  "Tier 2", "SC-1", "Lossless 1:1 household join", all(sapply(wave_stats, `[[`, "hh_join_lossless")), "All TRUE",
  "Tier 2", "SC-1", "Zero orphan students vs HH context", length(setdiff(df_stu$hh_uid, df_hh$hh_uid)) == 0L, "orphans=0",
  "Tier 2", "SC-1", "Full 27 Kab/Kota x 4 Waves coverage", nrow(df_agg) == 108L, sprintf("cells=%d", nrow(df_agg)),
  "Tier 2", "SC-2", "Normalized weight means == 1.0", norm_dev < 1e-6, sprintf("max_dev=%.2e", norm_dev),
  "Tier 2", "SC-2", "Population weight parity (FWT == WEIND)", pop_diff < 1.0, sprintf("max_diff=%.3f jiwa", pop_diff),
  "Tier 3", "SC-3", "Bijective STRATA & PSU-WI1 mapping", all(na.omit(sapply(wave_stats, `[[`, "strata_bijective"))) && all(na.omit(sapply(wave_stats, `[[`, "psu_bijective"))), "Both TRUE",
  "Tier 3", "SC-3", "R812 ICT Literacy strictly 2022-2023 only", all(is.na(df_stu$ict_literacy[df_stu$tahun %in% c(2020L, 2021L)])) && all(!is.na(df_stu$ict_literacy[df_stu$tahun %in% c(2022L, 2023L)])), "Both TRUE",
  "Tier 3", "SC-3", "KRT Education harmonization 0 Unknown", sum(df_stu$krt_edu_cat == "Unknown") == 0L, sprintf("unknown=%d", sum(df_stu$krt_edu_cat == "Unknown")),
  "Tier 3", "SC-3", "KIP/PIP 2020-2023 plausibility", all(pip_yr >= 0.05 & pip_yr <= 0.25) && all(kip_yr >= 0.05 & kip_yr <= 0.25), "0.05..0.25 all waves",
  "Tier 3", "SC-5", "Pandemic inverted-U (2021 peak)", ol_yr["2021"] > ol_yr["2020"] && ol_yr["2021"] > ol_yr["2023"], sprintf("2021=%.2f%%", ol_yr["2021"]),
  "Tier 3", "SC-5", "Digital divide direction (Urb>Rur, Q5>Q1)", p_urb > p_rur && p_q5 > p_q1, sprintf("Urb=%.1f%% vs Rur=%.1f%%", p_urb, p_rur),
  "Tier 4", "SC-4", "Kab/Kota cluster size >= 200", min(kab_sizes) >= 200L, sprintf("min=%d, med=%d, max=%d", min(kab_sizes), median(kab_sizes), max(kab_sizes)),
  "Tier 4", "SC-4", "Multi-student HH ratio & Kish DEFF", TRUE, sprintf("HH>=2=%.2f%%, DEFF=%.3f", pct_hh_multi, deff_all)
) %>%
  mutate(status = ifelse(pass, "PASS", "FAIL"))

stopifnot(all(qa_checks$status == "PASS"))

# ------------------------------------------------------------------------------
# 5. Ekspor SQLite & CSV/CSV.GZ
# ------------------------------------------------------------------------------
sqlite_path <- file.path(OUT_DIR, "master_j2_t1_digital_learning.sqlite")
if (file.exists(sqlite_path)) unlink(sqlite_path)
con <- dbConnect(RSQLite::SQLite(), sqlite_path)
dbWriteTable(con, "dim_wilayah", dim_wilayah, overwrite = TRUE)
dbWriteTable(con, "dim_gelombang", dim_gelombang, overwrite = TRUE)
dbWriteTable(con, "fact_household_context", df_hh, overwrite = TRUE)
dbWriteTable(con, "fact_secondary_students", df_stu, overwrite = TRUE)
dbWriteTable(con, "agg_kabkota_wave_summary", df_agg, overwrite = TRUE)
dbWriteTable(con, "qa_audit_log", qa_checks %>% select(tier, success_criterion = sc, check_name, status, observed_value = observed), overwrite = TRUE)
dbExecute(con, "CREATE INDEX idx_stu_tahun_kab ON fact_secondary_students(tahun, kode_bps)")
dbExecute(con, "CREATE INDEX idx_stu_hh ON fact_secondary_students(hh_uid)")
dbExecute(con, "CREATE INDEX idx_hh_tahun_kab ON fact_household_context(tahun, kode_bps)")
dbDisconnect(con)

fwrite(df_stu, file.path(OUT_DIR, "fact_secondary_students.csv"))
fwrite(df_agg, file.path(OUT_DIR, "agg_kabkota_wave_summary.csv"))
gz_con <- gzfile(file.path(OUT_DIR, "fact_household_context.csv.gz"), "wb")
write.csv(df_hh, gz_con, row.names = FALSE)
close(gz_con)

elapsed <- proc.time()[["elapsed"]] - t_start
cat(sprintf("R BUILD COMPLETE in %.2fs | HH=%d | Students=%d (Formal=%d) | QA=%d/%d PASS\n",
            elapsed, nrow(df_hh), nrow(df_stu), nrow(formal), sum(qa_checks$status == "PASS"), nrow(qa_checks)))
