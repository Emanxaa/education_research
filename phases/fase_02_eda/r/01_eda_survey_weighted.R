# ==============================================================================
# Fase 2 (R Side-by-Side): Survey-Weighted EDA & Visualisasi Dasar
# Menghasilkan Table 1, Uji Wald, & Grafik Economist/OWID (300 DPI)
# ==============================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(patchwork)
  library(scales)
})

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  f <- grep("^--file=", args, value = TRUE)
  if (length(f) > 0) dirname(normalizePath(sub("^--file=", "", f[1]), winslash = "/")) else getwd()
}

SCRIPT_DIR <- get_script_dir()
source(file.path(SCRIPT_DIR, "survey_utils.R"))

REPO_ROOT   <- find_repo_root(SCRIPT_DIR)
TABLES_DIR  <- file.path(REPO_ROOT, "tables")
FIGURES_DIR <- file.path(REPO_ROOT, "figures")
dir.create(TABLES_DIR, recursive = TRUE, showWarnings = FALSE)
dir.create(FIGURES_DIR, recursive = TRUE, showWarnings = FALSE)

# Palet Okabe-Ito ramah buta warna (selaras dengan notebook Python)
PAL <- list(
  blue = "#0072B2", orange = "#D55E00", green = "#009E73",
  purple = "#CC79A7", amber = "#E69F00", sky = "#56B4E9",
  grey = "#6B7280", dark = "#1F2937"
)

theme_pub <- function() {
  theme_minimal(base_size = 11) +
    theme(
      panel.grid.minor = element_blank(),
      panel.grid.major.x = element_blank(),
      panel.grid.major.y = element_line(color = "#E5E7EB", linewidth = 0.5),
      axis.line = element_line(color = "#444444", linewidth = 0.5),
      plot.title = element_text(face = "bold", size = 11.5),
      plot.subtitle = element_text(color = "#4B5563", size = 9.5),
      plot.caption = element_text(color = "#6B7280", size = 8.5, hjust = 0),
      legend.position = "bottom"
    )
}

# 1. Muat Data & Audit Diagnostik Awal
tabs <- load_tables(file.path(REPO_ROOT, "data", "master_j2_t1_digital_learning.sqlite"))
df_stu <- tabs$stu
df_hh  <- tabs$hh
df_agg <- tabs$agg
df_formal <- df_stu %>% filter(in_track_a_formal == 1L)

cat(sprintf("Students all=%d | Formal Track A=%d | Track B=%d | HH=%d\n",
            nrow(df_stu), nrow(df_formal), sum(df_stu$in_track_b_formal == 1L), nrow(df_hh)))

hh_multi <- df_formal %>% count(hh_uid)
cat(sprintf("Formal HH=%d | 1 siswa=%.2f%% | >=2 siswa=%.2f%%\n",
            nrow(hh_multi), mean(hh_multi$n == 1L) * 100, mean(hh_multi$n >= 2L) * 100))

# 2. Tabel 1 Terboboti + 95% CI Desain Survei (2020-2023)
work <- df_formal %>%
  mutate(
    `_tier_smp` = as.integer(school_tier == "Junior_Secondary"),
    `_tier_sma` = as.integer(school_tier == "Senior_General"),
    `_tier_smk` = as.integer(school_tier == "Senior_Vocational"),
    `_sector_swasta` = ifelse(is.na(school_sector), NA_real_, as.numeric(school_sector == "Swasta")),
    `_dev_hp_only` = as.integer(device_tier == "HP_Only"),
    `_dev_none` = as.integer(device_tier == "None"),
    `_krt_sma_plus` = as.integer(krt_edu_cat %in% c("Senior_SMA_SMK", "Tertiary_Univ"))
  )

specs <- list(
  list("Outcome Y1: Online Learning (%)", "online_learning", 100.0),
  list("Outcome Y2: ICT Literacy R812 (%)", "ict_literacy", 100.0),
  list("Wilayah: Perkotaan / Urban (%)", "r105_urban", 100.0),
  list("Gender: Perempuan (%)", "female", 100.0),
  list("Jenjang: SMP/MTs (%)", "_tier_smp", 100.0),
  list("Jenjang: SMA/MA (%)", "_tier_sma", 100.0),
  list("Jenjang: SMK/MAK (%)", "_tier_smk", 100.0),
  list("Sektor: Sekolah Swasta (%, 2022-23)", "_sector_swasta", 100.0),
  list("Perangkat: PC / Laptop / Tablet (%)", "has_computer_device", 100.0),
  list("Perangkat: HP Saja (%)", "_dev_hp_only", 100.0),
  list("Perangkat: Tidak Punya HP/PC (%)", "_dev_none", 100.0),
  list("Internet: Menggunakan Internet (%)", "uses_internet", 100.0),
  list("Internet di Rumah (%)", "internet_at_home", 100.0),
  list("Internet di Sekolah (%)", "internet_at_school", 100.0),
  list("Bantuan: KIP (%)", "has_kip", 100.0),
  list("Bantuan: PIP (%)", "has_pip", 100.0),
  list("KRT: Ijazah >= SMA/SMK (%)", "_krt_sma_plus", 100.0),
  list("Usia Siswa (Mean Tahun)", "age", 1.0),
  list("Pengeluaran per Kapita (Mean Rp)", "kapita", 1.0)
)

t1_rows <- list()
for (sp in specs) {
  lbl <- sp[[1]]; col <- sp[[2]]; sc <- sp[[3]]
  for (yr in c(2020L, 2021L, 2022L, 2023L)) {
    g <- work %>% filter(tahun == yr)
    if (all(is.na(g[[col]]))) next
    st <- svy_mean_ci(g, col, scale = sc)
    t1_rows[[length(t1_rows) + 1L]] <- data.frame(
      indikator = lbl, tahun = yr, n_sampel = st$n,
      pop_terboboti = round(st$pop, 1), kish_n_eff = round(st$n_eff, 1),
      est = round(st$est, 4), se = round(st$se, 4),
      ci_low = round(st$ci_low, 4), ci_high = round(st$ci_high, 4),
      stringsAsFactors = FALSE
    )
  }
}
df_t1 <- bind_rows(t1_rows)
write.csv(df_t1, file.path(TABLES_DIR, "r_table1_weighted_descriptive_2020_2023.csv"), row.names = FALSE)

# 3. Uji Wald Desain Survei (Track A & Track B)
wald_rows <- list()
add_wald <- function(track, outcome, yr, cname, res_df) {
  res_df$track <- track; res_df$outcome <- outcome; res_df$tahun <- yr; res_df$contrast <- cname
  res_df %>% select(track, outcome, tahun, contrast, everything())
}

for (yr in c(2020L, 2021L, 2022L, 2023L)) {
  g <- df_formal %>% filter(tahun == yr)
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track A", "online_learning", yr, "Urban vs Rural", svy_diff_wald_test(g, "online_learning", g$r105_urban == 1L, g$r105_urban == 0L))
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track A", "online_learning", yr, "SES Q5 vs Q1", svy_diff_wald_test(g, "online_learning", g$exp_quintile == 5L, g$exp_quintile == 1L))
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track A", "online_learning", yr, "PC/Laptop vs HP Only", svy_diff_wald_test(g, "online_learning", g$device_tier == "PC_Laptop_Tablet", g$device_tier == "HP_Only"))
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track A", "online_learning", yr, "Female vs Male", svy_diff_wald_test(g, "online_learning", g$female == 1L, g$female == 0L))
}
for (yr in c(2022L, 2023L)) {
  g <- df_formal %>% filter(tahun == yr)
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track B", "ict_literacy", yr, "Urban vs Rural", svy_diff_wald_test(g, "ict_literacy", g$r105_urban == 1L, g$r105_urban == 0L))
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track B", "ict_literacy", yr, "SES Q5 vs Q1", svy_diff_wald_test(g, "ict_literacy", g$exp_quintile == 5L, g$exp_quintile == 1L))
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track B", "ict_literacy", yr, "PC/Laptop vs HP Only", svy_diff_wald_test(g, "ict_literacy", g$device_tier == "PC_Laptop_Tablet", g$device_tier == "HP_Only"))
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track B", "ict_literacy", yr, "Swasta vs Negeri", svy_diff_wald_test(g, "ict_literacy", g$school_sector == "Swasta", g$school_sector == "Negeri"))
  wald_rows[[length(wald_rows) + 1L]] <- add_wald("Track B", "ict_literacy", yr, "SMK vs SMP", svy_diff_wald_test(g, "ict_literacy", g$school_tier == "Senior_Vocational", g$school_tier == "Junior_Secondary"))
}
df_wald <- bind_rows(wald_rows)
write.csv(df_wald, file.path(TABLES_DIR, "r_table_eda_disparity_tests.csv"), row.names = FALSE)
cat("\n=== UJI WALD DESAIN SURVEI (R survey::svycontrast) ===\n")
print(df_wald %>% select(track, tahun, contrast, pct_high, pct_low, diff_pp, se_diff_pp, z_stat, p_value))

# 4. Visualisasi Track A Trends (r_eda_fig1_track_a_trends.png)
tr_urb <- svy_subgroup_grid(df_formal, "online_learning", "r105_urban") %>%
  mutate(Kelompok = ifelse(r105_urban == 1L, "Perkotaan (Urban)", "Perdesaan (Rural)"))
tr_q <- svy_subgroup_grid(df_formal, "online_learning", "exp_quintile") %>%
  filter(exp_quintile %in% c(1L, 5L)) %>%
  mutate(Kelompok = ifelse(exp_quintile == 5L, "Q5 (Terkaya)", "Q1 (Termiskin)"))
tr_a <- bind_rows(tr_q %>% select(tahun, Kelompok, pct, ci_low, ci_high),
                  tr_urb %>% select(tahun, Kelompok, pct, ci_low, ci_high))

p1a <- ggplot(tr_a, aes(x = tahun, y = pct, color = Kelompok, fill = Kelompok, linetype = Kelompok)) +
  geom_ribbon(aes(ymin = ci_low, ymax = ci_high), alpha = 0.12, color = NA) +
  geom_line(linewidth = 1.05) + geom_point(size = 2.4) +
  scale_color_manual(values = c("Q5 (Terkaya)" = PAL$blue, "Q1 (Termiskin)" = PAL$orange, "Perkotaan (Urban)" = PAL$green, "Perdesaan (Rural)" = PAL$grey)) +
  scale_fill_manual(values = c("Q5 (Terkaya)" = PAL$blue, "Q1 (Termiskin)" = PAL$orange, "Perkotaan (Urban)" = PAL$green, "Perdesaan (Rural)" = PAL$grey)) +
  scale_linetype_manual(values = c("Q5 (Terkaya)" = "solid", "Q1 (Termiskin)" = "solid", "Perkotaan (Urban)" = "dashed", "Perdesaan (Rural)" = "dashed")) +
  scale_y_continuous(limits = c(0, 100)) + scale_x_continuous(breaks = 2020:2023) +
  labs(title = "A. Kesenjangan SES (Q5 vs Q1) & Kota-Desa (R)", x = NULL, y = "Online Learning Terboboti (%)") +
  theme_pub()

tr_dev <- svy_subgroup_grid(df_formal, "online_learning", "device_tier")
p1b <- ggplot(tr_dev, aes(x = tahun, y = pct, color = device_tier, fill = device_tier)) +
  geom_ribbon(aes(ymin = ci_low, ymax = ci_high), alpha = 0.12, color = NA) +
  geom_line(linewidth = 1.1) + geom_point(size = 2.5) +
  scale_color_manual(values = c("PC_Laptop_Tablet" = PAL$blue, "HP_Only" = PAL$amber, "None" = PAL$orange)) +
  scale_fill_manual(values = c("PC_Laptop_Tablet" = PAL$blue, "HP_Only" = PAL$amber, "None" = PAL$orange)) +
  scale_y_continuous(limits = c(0, 100)) + scale_x_continuous(breaks = 2020:2023) +
  labs(title = "B. Kesenjangan Tier Perangkat TIK (R)", x = NULL, y = NULL, color = "Perangkat", fill = "Perangkat") +
  theme_pub()

fig1 <- (p1a | p1b) +
  plot_annotation(
    title = "Trajektori Pembelajaran Daring Siswa Menengah Formal di Jawa Barat (Track A, 2020-2023)",
    caption = "Sumber: BPS RI, SUSENAS Maret 2020-2023 (N=28,556). Pita bayangan = 95% CI berbasis R survey::svydesign."
  )
ggsave(file.path(FIGURES_DIR, "r_eda_fig1_track_a_trends.png"), fig1, width = 13.5, height = 5.2, dpi = 300)

# 5. Visualisasi Track B Kuadran & ICT Divides (r_eda_fig2_track_b_ict_divides.png)
df_tb <- df_formal %>% filter(in_track_b_formal == 1L) %>%
  mutate(
    q_both = as.integer(online_learning == 1L & ict_literacy == 1),
    q_ol_only = as.integer(online_learning == 1L & ict_literacy == 0),
    q_ict_only = as.integer(online_learning == 0L & ict_literacy == 1),
    q_neither = as.integer(online_learning == 0L & ict_literacy == 0)
  )
quad_df <- bind_rows(lapply(c(2022L, 2023L), function(yr) {
  g <- df_tb %>% filter(tahun == yr)
  bind_rows(
    data.frame(tahun = factor(yr), kuadran = "Both (OL=1 & ICT-L=1)", pct = svy_mean_ci(g, "q_both", scale = 100)$est),
    data.frame(tahun = factor(yr), kuadran = "OL Only (OL=1, ICT-L=0)", pct = svy_mean_ci(g, "q_ol_only", scale = 100)$est),
    data.frame(tahun = factor(yr), kuadran = "ICT-L Only (OL=0, ICT-L=1)", pct = svy_mean_ci(g, "q_ict_only", scale = 100)$est),
    data.frame(tahun = factor(yr), kuadran = "Neither (OL=0 & ICT-L=0)", pct = svy_mean_ci(g, "q_neither", scale = 100)$est)
  )
}))
quad_df$kuadran <- factor(quad_df$kuadran, levels = rev(c("Both (OL=1 & ICT-L=1)", "OL Only (OL=1, ICT-L=0)", "ICT-L Only (OL=0, ICT-L=1)", "Neither (OL=0 & ICT-L=0)")))

p2a <- ggplot(quad_df, aes(x = tahun, y = pct, fill = kuadran)) +
  geom_col(width = 0.52, color = "white") +
  geom_text(aes(label = sprintf("%.1f%%", pct)), position = position_stack(vjust = 0.5), color = "white", fontface = "bold", size = 3.5) +
  scale_fill_manual(values = c("Both (OL=1 & ICT-L=1)" = PAL$green, "OL Only (OL=1, ICT-L=0)" = PAL$sky, "ICT-L Only (OL=0, ICT-L=1)" = PAL$amber, "Neither (OL=0 & ICT-L=0)" = PAL$orange)) +
  guides(fill = guide_legend(nrow = 2, byrow = TRUE)) +
  labs(title = "A. OL x Structured ICT Learning Quadrants (R)", x = NULL, y = "Student Share (%)", fill = NULL) +
  theme_pub()

ict_sub <- bind_rows(
  svy_subgroup_grid(df_tb, "ict_literacy", "device_tier") %>% rename(sub = device_tier) %>% mutate(sub = paste("Device:", sub)),
  svy_subgroup_grid(df_tb, "ict_literacy", "exp_quintile") %>% filter(exp_quintile %in% c(1L, 5L)) %>% mutate(sub = ifelse(exp_quintile == 5L, "SES: Q5 Richest", "SES: Q1 Poorest")) %>% select(-exp_quintile),
  svy_subgroup_grid(df_tb, "ict_literacy", "school_tier") %>% rename(sub = school_tier) %>% mutate(sub = paste("Tier:", sub))
)
p2b <- ggplot(ict_sub, aes(x = reorder(sub, pct), y = pct, fill = factor(tahun))) +
  geom_col(position = position_dodge(width = 0.72), width = 0.65) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), position = position_dodge(width = 0.72), width = 0.22) +
  coord_flip() +
  scale_fill_manual(values = c("2022" = PAL$sky, "2023" = PAL$blue)) +
  labs(title = "B. Structured ICT Learning (R812) by Subgroup (R)", x = NULL, y = "Structured ICT Learning R812 (%, 95% CI)", fill = "Wave") +
  theme_pub()

fig2 <- (p2a | p2b) +
  plot_layout(widths = c(1, 1.3)) +
  plot_annotation(title = "Post-Pandemic Divergence: Online Learning vs Structured ICT Learning (R812, Track B, N=14,063)")
ggsave(file.path(FIGURES_DIR, "r_eda_fig2_track_b_ict_divides.png"), fig2, width = 13.8, height = 5.4, dpi = 300)

# 6. Visualisasi 27 Kab/Kota (r_eda_fig3_kabkota_27_disparity.png)
reg <- df_agg %>% filter(tahun %in% c(2022L, 2023L)) %>%
  select(tahun, kode_bps, nama_wilayah_std, tipe_wilayah, weighted_ict_literacy_pct, weighted_pc_laptop_pct) %>%
  pivot_wider(names_from = tahun, values_from = c(weighted_ict_literacy_pct, weighted_pc_laptop_pct)) %>%
  mutate(delta_ict = weighted_ict_literacy_pct_2023 - weighted_ict_literacy_pct_2022,
         arah = ifelse(delta_ict > 0, "Naik (4 wilayah)", "Turun (23 wilayah)"),
         label = gsub("^KABUPATEN ", "Kab. ", gsub("^KOTA ", "Kota ", nama_wilayah_std))) %>%
  arrange(weighted_ict_literacy_pct_2023)
reg$label <- factor(reg$label, levels = reg$label)

p3a <- ggplot(reg, aes(y = label)) +
  geom_segment(aes(x = weighted_ict_literacy_pct_2022, xend = weighted_ict_literacy_pct_2023, yend = label, color = arah), linewidth = 1.0) +
  geom_point(aes(x = weighted_ict_literacy_pct_2022), color = PAL$sky, size = 2.6) +
  geom_point(aes(x = weighted_ict_literacy_pct_2023), color = PAL$blue, size = 3.0) +
  scale_color_manual(values = c("Naik (4 wilayah)" = PAL$green, "Turun (23 wilayah)" = "#9CA3AF")) +
  labs(title = "A. Structured ICT Learning (R812) Change, 27 Districts (2022 -> 2023)", x = "Weighted Structured ICT Learning R812 (%)", y = NULL, color = NULL) +
  theme_pub()

r_pear <- cor(reg$weighted_pc_laptop_pct_2023, reg$weighted_ict_literacy_pct_2023)
p3b <- ggplot(reg, aes(x = weighted_pc_laptop_pct_2023, y = weighted_ict_literacy_pct_2023)) +
  geom_point(aes(color = tipe_wilayah, shape = tipe_wilayah), size = 3.0, alpha = 0.9) +
  geom_smooth(method = "lm", se = FALSE, linetype = "dashed", color = PAL$dark, linewidth = 0.9) +
  scale_color_manual(values = c("KOTA" = PAL$blue, "KABUPATEN" = PAL$orange)) +
  labs(title = sprintf("B. PC/Laptop Access vs R812 in 2023 (r = %.2f)", r_pear),
       x = "PC / Laptop / Tablet Use in 2023 (%)", y = "Structured ICT Learning R812 in 2023 (%)", color = NULL, shape = NULL) +
  theme_pub()

fig3 <- (p3a | p3b) + plot_layout(widths = c(1.3, 1.0)) +
  plot_annotation(title = "Ketimpangan Spasial Antar-27 Kabupaten/Kota Jawa Barat (R survey + ggplot2)")
ggsave(file.path(FIGURES_DIR, "r_eda_fig3_kabkota_27_disparity.png"), fig3, width = 14.5, height = 8.0, dpi = 300)

cat("R EDA COMPLETE: r_table1, r_table_eda_disparity_tests, & r_eda_fig1..3 saved cleanly.\n")
