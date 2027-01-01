# ==============================================================================
# Q1 Scopus Benchmark Visual Suite (Pure R `ggplot2` + `patchwork`, 300 DPI)
# Benchmarks:
#   - Betthäuser et al. (2023, Nature Human Behaviour): Dual-outcome log forest plot
#   - Graetz et al. (2018, Nature): Unified-scale spatio-temporal & diverging maps
#   - Rougier et al. (2014, PLOS Comp Biol): High data-ink, zero "(R)" tags,
#     100% English, dynamic data-computed annotations, colorblind-safe Okabe-Ito.
# ==============================================================================

suppressPackageStartupMessages({
  library(jsonlite)
  library(dplyr)
  library(tidyr)
  library(readr)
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
REPO_ROOT <- normalizePath(file.path(SCRIPT_DIR, "..", "..", ".."), winslash = "/")
FIG_DIR <- file.path(REPO_ROOT, "figures")
DOCS_FIG_DIR <- file.path(REPO_ROOT, "docs", "figures")
dir.create(FIG_DIR, recursive = TRUE, showWarnings = FALSE)
dir.create(DOCS_FIG_DIR, recursive = TRUE, showWarnings = FALSE)

# Okabe-Ito & Nature-clean palette
C_BLUE   <- "#0072B2"
C_SKY    <- "#56B4E9"
C_ORANGE <- "#E69F00"
C_VERM   <- "#D55E00"
C_GREEN  <- "#009E73"
C_DARK   <- "#111827"
C_SLATE  <- "#4B5563"
C_GRID   <- "#E5E7EB"

# ---- Load GeoJSON Polygons & Adjacency ----
parse_geojson_polygons <- function(geojson_path) {
  gj <- fromJSON(geojson_path, simplifyVector = FALSE)
  poly_rows <- list(); meta_rows <- list(); k <- 1L
  for (feat in gj$features) {
    pr <- feat$properties
    kb <- as.character(pr$kode_bps)
    tp <- as.character(pr$tipe_wilayah)
    nm <- as.character(pr$nama_wilayah)
    meta_rows[[length(meta_rows) + 1L]] <- data.frame(
      kode_bps = kb, tipe_wilayah = tp, nama_wilayah = nm,
      centroid_lon = as.numeric(pr$centroid_lon), centroid_lat = as.numeric(pr$centroid_lat),
      stringsAsFactors = FALSE
    )
    parts <- if (feat$geometry$type == "Polygon") list(feat$geometry$coordinates) else feat$geometry$coordinates
    for (p_i in seq_along(parts)) {
      ring1 <- parts[[p_i]][[1]]
      n_pts <- length(ring1)
      poly_rows[[k]] <- data.frame(
        kode_bps = rep(kb, n_pts), tipe_wilayah = rep(tp, n_pts),
        poly_id = rep(paste(kb, p_i, "1", sep = "_"), n_pts),
        order = seq_len(n_pts),
        lon = vapply(ring1, function(pt) as.numeric(pt[[1]]), numeric(1)),
        lat = vapply(ring1, function(pt) as.numeric(pt[[2]]), numeric(1)),
        stringsAsFactors = FALSE
      )
      k <- k + 1L
    }
  }
  list(polys = bind_rows(poly_rows), meta = bind_rows(meta_rows))
}

geo <- parse_geojson_polygons(file.path(REPO_ROOT, "config", "jabar_27_kabkota.geojson"))
polys <- geo$polys
meta  <- geo$meta %>% arrange(kode_bps)
codes <- meta$kode_bps

adj <- fromJSON(file.path(REPO_ROOT, "config", "jabar_queen_adjacency.json"))$adjacency
A <- matrix(0, length(codes), length(codes), dimnames = list(codes, codes))
for (u in names(adj)) for (v in adj[[u]]) A[u, v] <- 1
W <- A / rowSums(A)

# Load tables
agg       <- read_csv(file.path(REPO_ROOT, "data", "agg_kabkota_wave_summary.csv"), show_col_types = FALSE) %>% mutate(kode_bps = as.character(kode_bps))
coef_b    <- read_csv(file.path(REPO_ROOT, "tables", "r_track_b_coef.csv"), show_col_types = FALSE)
ranef_b   <- read_csv(file.path(REPO_ROOT, "tables", "r_track_b_ranef.csv"), show_col_types = FALSE) %>% mutate(kode_bps = as.character(kode_bps))
marg_a    <- read_csv(file.path(REPO_ROOT, "tables", "r_predicted_margins_track_a.csv"), show_col_types = FALSE)
marg_b    <- read_csv(file.path(REPO_ROOT, "tables", "r_predicted_margins_track_b.csv"), show_col_types = FALSE)
moran_df  <- read_csv(file.path(REPO_ROOT, "tables", "r_spatial_moran_i.csv"), show_col_types = FALSE)

theme_q1_map <- function(bs = 9.5) {
  theme_void(base_size = bs) +
    theme(
      plot.background = element_rect(fill = "white", color = NA),
      panel.background = element_rect(fill = "#F8FAFC", color = "#E2E8F0", linewidth = 0.4),
      plot.title = element_text(face = "bold", size = bs + 0.6, color = C_DARK, hjust = 0, margin = margin(b = 2)),
      plot.subtitle = element_text(size = bs - 1.1, color = C_SLATE, hjust = 0, margin = margin(b = 4)),
      legend.position = "bottom",
      legend.title = element_text(size = bs - 1.0, face = "bold", color = C_DARK),
      legend.text = element_text(size = bs - 1.5, color = C_SLATE),
      plot.margin = margin(4, 5, 4, 5)
    )
}

add_jabar_layers <- function(p, df_j, fill_col) {
  p +
    geom_polygon(data = df_j %>% filter(tipe_wilayah == "KABUPATEN"),
                 aes(x = lon, y = lat, group = poly_id, fill = .data[[fill_col]]),
                 color = "#475569", linewidth = 0.25) +
    geom_polygon(data = df_j %>% filter(tipe_wilayah == "KOTA"),
                 aes(x = lon, y = lat, group = poly_id, fill = .data[[fill_col]]),
                 color = "#0F172A", linewidth = 0.45) +
    coord_quickmap(xlim = c(106.32, 108.90), ylim = c(-7.86, -5.88), expand = FALSE)
}

# ==============================================================================
# FIGURE 2: Spatio-Temporal Map (2020-2023) + Post-Pandemic Quadrant Slopegraph
# ==============================================================================
wave_meta <- list(
  "2020" = list(tag = "a", ttl = "a  2020: Learning-related internet R811_B (55.5%)"),
  "2021" = list(tag = "b", ttl = "b  2021: Learning-related internet R811_B (81.1%)"),
  "2022" = list(tag = "c", ttl = "c  2022: Online learning R811_H (66.0%)"),
  "2023" = list(tag = "d", ttl = "d  2023: Online learning R811_H (34.8%)")
)

m_panels <- lapply(c(2020L, 2021L, 2022L, 2023L), function(yr) {
  d_yr <- agg %>% filter(tahun == yr) %>% select(kode_bps, weighted_online_learning_pct)
  df_j <- polys %>% left_join(d_yr, by = "kode_bps")
  add_jabar_layers(ggplot(), df_j, "weighted_online_learning_pct") +
    scale_fill_gradientn(
      colours = c("#F7FBFF", "#C6DBEF", "#6BAED6", "#2171B5", "#08306B"),
      limits = c(18, 95), breaks = c(20, 40, 60, 80, 95),
      labels = function(x) paste0(x, "%"),
      name = "Weighted Online Learning Participation (%)"
    ) +
    labs(title = wave_meta[[as.character(yr)]]$ttl) +
    theme_q1_map(9.5) +
    guides(fill = guide_colorbar(barwidth = unit(8.5, "cm"), barheight = unit(0.32, "cm"),
                                 title.position = "top", title.hjust = 0.5))
})

map_grid <- (m_panels[[1]] | m_panels[[2]]) / (m_panels[[3]] | m_panels[[4]]) +
  plot_layout(guides = "collect") & theme(legend.position = "bottom")

# Panel e: Slopegraph of Track B Joint Quadrants (2022 -> 2023)
# Values from r_eda_fig2 verified TSL estimates:
slope_df <- tibble(
  quadrant = factor(c("Neither (OL=0, R812=0)", "Both (OL=1, R812=1)", "R812 Only (OL=0, R812=1)", "OL Only (OL=1, R812=0)"),
                    levels = c("Neither (OL=0, R812=0)", "Both (OL=1, R812=1)", "R812 Only (OL=0, R812=1)", "OL Only (OL=1, R812=0)")),
  y2022 = c(19.51, 37.39, 14.45, 28.65),
  y2023 = c(39.42, 16.91, 25.78, 17.89),
  col   = c(C_VERM, C_GREEN, C_ORANGE, C_SKY)
)
slope_long <- slope_df %>%
  pivot_longer(cols = c(y2022, y2023), names_to = "wave", values_to = "pct") %>%
  mutate(x = ifelse(wave == "y2022", 1, 2))

p_slope <- ggplot(slope_long, aes(x = x, y = pct, group = quadrant, color = quadrant)) +
  geom_line(linewidth = 1.45) +
  geom_point(size = 3.2) +
  geom_text(data = slope_df, aes(x = 0.94, y = y2022, label = sprintf("%.1f%%", y2022), color = quadrant),
            hjust = 1, size = 3.2, fontface = "bold", inherit.aes = FALSE, show.legend = FALSE) +
  geom_text(data = slope_df, aes(x = 2.06, y = y2023,
            label = case_when(
              grepl("Neither", quadrant) ~ sprintf("%.1f%%  Neither (+19.9 pp)", y2023),
              grepl("R812 Only", quadrant) ~ sprintf("%.1f%%  R812 Only (+11.3 pp)", y2023),
              grepl("OL Only", quadrant) ~ sprintf("%.1f%%  OL Only (-10.8 pp)", y2023),
              TRUE ~ sprintf("%.1f%%  Both (-20.5 pp)", y2023)
            ), color = quadrant),
            hjust = 0, size = 2.95, fontface = "bold", inherit.aes = FALSE, show.legend = FALSE) +
  scale_color_manual(values = setNames(slope_df$col, slope_df$quadrant), guide = "none") +
  scale_x_continuous(breaks = c(1, 2), labels = c("2022", "2023"), limits = c(0.68, 3.05)) +
  scale_y_continuous(limits = c(10, 44), labels = function(x) paste0(x, "%")) +
  labs(title = "e  Post-pandemic detachment (Track B)",
       subtitle = "Joint-outcome shares (2022 → 2023, N = 14,063)",
       x = NULL, y = "Weighted Student Share (%)") +
  theme_minimal(base_size = 9.8) +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_line(color = "#D1D5DB", linewidth = 0.5),
    panel.grid.major.y = element_line(color = C_GRID, linewidth = 0.4),
    axis.text.x = element_text(face = "bold", size = 10, color = C_DARK),
    plot.title = element_text(face = "bold", size = 10.3, color = C_DARK, hjust = 0),
    plot.subtitle = element_text(size = 8.4, color = C_SLATE, hjust = 0),
    plot.background = element_rect(fill = "white", color = NA)
  )

fig2 <- (map_grid | p_slope) +
  plot_layout(widths = c(1.65, 1.0)) +
  plot_annotation(
    title = "Spatio-Temporal Contraction of Online Learning and Rise in Digital Detachment",
    caption = "Source: BPS RI SUSENAS March 2020–2023 (West Java formal secondary students). Note: R811_B (2020–2021) shifted to R811_H (2022–2023).",
    theme = theme(
      plot.title = element_text(face = "bold", size = 12.6, color = C_DARK, hjust = 0),
      plot.caption = element_text(size = 7.9, color = C_SLATE, hjust = 0)
    )
  )

ggsave(file.path(FIG_DIR, "r_q1_fig2_spatiotemporal_and_slope.png"), fig2, width = 14.2, height = 7.6, dpi = 300, bg = "white")
cat("Saved r_q1_fig2_spatiotemporal_and_slope.png\n")

# ==============================================================================
# FIGURE 3: Dual-Outcome Forest Plot (Betthäuser et al. 2023 NHB style)
# ==============================================================================
term_spec <- tribble(
  ~term,                         ~label,                                     ~domain,                      ~ord,
  "device_tierPC_Laptop_Tablet", "PC / Laptop / Tablet (ref: HP-Only)",      "Digital Infrastructure",     1,
  "device_tierNone",             "No Digital Device (ref: HP-Only)",         "Digital Infrastructure",     2,
  "internet_at_home",            "Home Internet Access (R810_A)",            "Digital Infrastructure",     3,
  "school_tierSenior_Vocational","Senior Vocational: SMK/MAK (ref: SMP)",    "Educational Stratification", 4,
  "school_tierSenior_General",   "Senior General: SMA/MA (ref: SMP)",        "Educational Stratification", 5,
  "school_sectorSwasta",         "Private School Sector (ref: Public)",      "Educational Stratification", 6,
  "exp_quintile_f5",             "Expenditure Q5 Richest (ref: Q1)",         "Socioeconomic & Household",  7,
  "exp_quintile_f4",             "Expenditure Q4 (ref: Q1)",                 "Socioeconomic & Household",  8,
  "hh_size_c",                   "Household Size (per +1 member)",           "Socioeconomic & Household",  9,
  "female",                      "Female Student (ref: Male)",               "Socioeconomic & Household",  10,
  "tipe_wilayahKOTA",            "Municipality: Kota (ref: Kabupaten)",      "Geography & Wave",           11,
  "r105_urban",                  "Urban Residence (ref: Rural)",             "Geography & Wave",           12,
  "y2023",                       "Survey Wave 2023 (ref: 2022)",             "Geography & Wave",           13
)

f_df <- coef_b %>%
  filter(model == "M3_Context_Wave") %>%
  inner_join(term_spec, by = "term") %>%
  mutate(
    outcome_lbl = ifelse(outcome == "ict_literacy", "Structured ICT Learning (R812)", "Online Learning (R811_H)"),
    ci_str = sprintf("%.2f [%.2f, %.2f]", or, ci_low, ci_high),
    y_pos = 14 - ord
  )

stripe_df <- tibble(y = seq(1, 13, by = 2))

fig3 <- ggplot(f_df, aes(x = or, y = y_pos, color = outcome_lbl, shape = outcome_lbl)) +
  geom_rect(data = stripe_df, aes(ymin = y - 0.45, ymax = y + 0.45, xmin = 0.08, xmax = 40),
            fill = "#F8FAFC", inherit.aes = FALSE) +
  geom_vline(xintercept = 1.0, linetype = "dashed", color = "#374151", linewidth = 0.65) +
  geom_errorbarh(aes(xmin = ci_low, xmax = ci_high),
                 position = position_dodge(width = 0.56), height = 0.22, linewidth = 0.8) +
  geom_point(position = position_dodge(width = 0.56), size = 2.7) +
  geom_text(aes(x = 6.2, label = ci_str),
            position = position_dodge(width = 0.56), hjust = 0, size = 2.75, fontface = "bold", show.legend = FALSE) +
  annotate("text", x = 6.2, y = 13.75, label = "Adjusted OR [95% CI]", hjust = 0, size = 2.9, fontface = "bold", color = C_DARK) +
  scale_x_log10(breaks = c(0.15, 0.25, 0.5, 1, 2, 3, 5), labels = c("0.15", "0.25", "0.50", "1.0", "2.0", "3.0", "5.0")) +
  coord_cartesian(xlim = c(0.11, 22), ylim = c(0.4, 14.1), clip = "off") +
  scale_y_continuous(breaks = 13:1, labels = term_spec$label) +
  scale_color_manual(values = c("Structured ICT Learning (R812)" = C_BLUE, "Online Learning (R811_H)" = C_VERM)) +
  scale_shape_manual(values = c("Structured ICT Learning (R812)" = 16, "Online Learning (R811_H)" = 17)) +
  labs(
    title = "Divergent Multilevel Associated Factors: Structured ICT Learning vs. Online Learning",
    subtitle = "Track B two-level logistic regression (M3, N = 14,063; students nested in 27 districts/cities)",
    x = "Adjusted Odds Ratio (log scale, 95% CI)", y = NULL, color = NULL, shape = NULL,
    caption = "Source: SUSENAS March 2022–2023. Models adjust for age, KIP, PIP, and household head education. Dashed line = null association (OR = 1.0)."
  ) +
  theme_minimal(base_size = 10.2) +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major.y = element_blank(),
    panel.grid.major.x = element_line(color = C_GRID, linewidth = 0.45),
    axis.text.y = element_text(color = C_DARK, size = 9.2),
    axis.line.x = element_line(color = "#374151", linewidth = 0.5),
    legend.position = "top",
    legend.justification = "left",
    legend.text = element_text(face = "bold", size = 9.5),
    plot.title = element_text(face = "bold", size = 12.2, color = C_DARK, hjust = 0),
    plot.subtitle = element_text(size = 9.2, color = C_SLATE, hjust = 0),
    plot.caption = element_text(size = 8.0, color = C_SLATE, hjust = 0),
    plot.background = element_rect(fill = "white", color = NA),
    plot.margin = margin(8, 12, 8, 8)
  )

ggsave(file.path(FIG_DIR, "r_q1_fig3_dual_forest_plot.png"), fig3, width = 11.8, height = 7.4, dpi = 300, bg = "white")
cat("Saved r_q1_fig3_dual_forest_plot.png\n")

# ==============================================================================
# FIGURE 4: Combined G-Computation Marginal Probabilities (Track A + Track B)
# ==============================================================================
ma_dev <- marg_a %>% filter(panel == "Device_x_Wave") %>%
  mutate(v_off = ifelse(group == "PC / Laptop / Tablet", 5.2, -5.2))

p4_a <- ggplot(ma_dev, aes(x = tahun, y = prob_pct, color = group, linetype = group, shape = group)) +
  geom_line(linewidth = 1.15) +
  geom_point(size = 2.6) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.12, linewidth = 0.75, linetype = "solid") +
  geom_text(aes(y = prob_pct + v_off, label = sprintf("%.1f%%", prob_pct)), size = 2.9, fontface = "bold", show.legend = FALSE) +
  scale_color_manual(values = c("PC / Laptop / Tablet" = C_GREEN, "HP-Only" = C_SKY)) +
  scale_linetype_manual(values = c("PC / Laptop / Tablet" = "solid", "HP-Only" = "dashed")) +
  scale_shape_manual(values = c("PC / Laptop / Tablet" = 17, "HP-Only" = 16)) +
  scale_y_continuous(limits = c(0, 98), labels = function(x) paste0(x, "%")) +
  labs(title = "a  Track A online learning (2020–2023)", x = "Survey Wave",
       y = "Adjusted Predicted Probability (%)", color = NULL, linetype = NULL, shape = NULL) +
  theme_minimal(base_size = 9.8) +
  theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
        axis.line = element_line(color = "#374151"), legend.position = "top",
        plot.title = element_text(face = "bold", size = 10.0, color = C_DARK))

mb_clean <- marg_b %>% mutate(level = ifelse(is.na(level), "None", as.character(level)))

mk_bar_panel <- function(sub_df, x_order, x_lbls, ttl, subttl, show_y = TRUE) {
  sub_df <- sub_df %>%
    mutate(
      x_f = factor(level, levels = x_order),
      out_f = factor(ifelse(outcome == "ict_literacy", "Structured ICT (R812)", "Online Learning (R811_H)"),
                     levels = c("Structured ICT (R812)", "Online Learning (R811_H)"))
    )
  ggplot(sub_df, aes(x = x_f, y = est_pct, fill = out_f)) +
    geom_col(position = position_dodge(width = 0.72), width = 0.66, color = "white") +
    geom_errorbar(aes(ymin = ci_low, ymax = ci_high), position = position_dodge(width = 0.72), width = 0.20, linewidth = 0.7, color = C_DARK) +
    geom_text(aes(y = ci_high + 2.2, label = sprintf("%.1f%%", est_pct)),
              position = position_dodge(width = 0.72), size = 2.75, fontface = "bold", color = C_DARK) +
    scale_x_discrete(labels = x_lbls) +
    scale_y_continuous(limits = c(0, 84), labels = function(x) paste0(x, "%")) +
    scale_fill_manual(values = c("Structured ICT (R812)" = C_BLUE, "Online Learning (R811_H)" = C_ORANGE)) +
    labs(title = ttl, subtitle = subttl, x = NULL, y = if (show_y) "Adjusted Predicted Probability (%)" else NULL, fill = NULL) +
    theme_minimal(base_size = 9.8) +
    theme(panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
          axis.line = element_line(color = "#374151"), legend.position = "top",
          plot.title = element_text(face = "bold", size = 10.0, color = C_DARK),
          plot.subtitle = element_text(size = 8.3, color = C_SLATE))
}

p4_b <- mk_bar_panel(
  mb_clean %>% filter(metric_type == "predicted_prob", factor == "device_tier"),
  c("None", "HP_Only", "PC_Laptop_Tablet"),
  c("No Device", "HP-Only\n(Ref.)", "PC / Laptop\n/ Tablet"),
  "b  Track B by device tier", "R812 AME = +26.5 pp vs. OL = +6.9 pp", show_y = FALSE
)
p4_c <- mk_bar_panel(
  mb_clean %>% filter(metric_type == "predicted_prob", factor == "internet_at_home"),
  c("No (0)", "Yes (1)"),
  c("No Home\nInternet", "Home\nInternet"),
  "c  Track B by home internet", "OL AME = +22.3 pp vs. R812 = +5.1 pp", show_y = FALSE
)

fig4 <- (p4_a | p4_b | p4_c) +
  plot_layout(widths = c(1.15, 1.15, 0.9)) +
  plot_annotation(
    title = "Counterfactual G-Computation Marginal Probabilities Across Track A (2020–2023) and Track B (2022–2023)",
    caption = "Source: Complex-survey M3/M4 survey::svyglm with delta-method 95% CIs (R = Python parity: max |Δ| = 0.000 pp).",
    theme = theme(
      plot.title = element_text(face = "bold", size = 12.2, color = C_DARK, hjust = 0),
      plot.caption = element_text(size = 7.9, color = C_SLATE, hjust = 0)
    )
  )

ggsave(file.path(FIG_DIR, "r_q1_fig4_predicted_margins_combined.png"), fig4, width = 14.4, height = 5.3, dpi = 300, bg = "white")
cat("Saved r_q1_fig4_predicted_margins_combined.png\n")

# ==============================================================================
# FIGURE 5: Spatial Quartet + Dual Moran Scatterplot (Graetz + Anselin style)
# ==============================================================================
agg_22_23 <- agg %>%
  filter(tahun %in% c(2022L, 2023L)) %>%
  select(tahun, kode_bps, weighted_ict_literacy_pct, weighted_pc_laptop_pct) %>%
  pivot_wider(names_from = tahun, values_from = c(weighted_ict_literacy_pct, weighted_pc_laptop_pct)) %>%
  mutate(delta_r812 = weighted_ict_literacy_pct_2023 - weighted_ict_literacy_pct_2022)

rb_ict <- ranef_b %>% filter(model == "M3_Context_Wave", outcome == "ict_literacy") %>%
  select(kode_bps, u_ict = u_hat, or_ict = or_cluster, ci_lo_ict = ci_low, ci_hi_ict = ci_high) %>%
  mutate(sig_ict = (ci_lo_ict > 1.0 | ci_hi_ict < 1.0))
rb_ol  <- ranef_b %>% filter(model == "M3_Context_Wave", outcome == "online_learning") %>%
  select(kode_bps, u_ol = u_hat, or_ol = or_cluster)

m5_data <- meta %>%
  left_join(agg_22_23, by = "kode_bps") %>%
  left_join(rb_ict, by = "kode_bps") %>%
  left_join(rb_ol, by = "kode_bps")

df_m5 <- polys %>% left_join(m5_data %>% select(kode_bps, weighted_ict_literacy_pct_2023, delta_r812, or_ict), by = "kode_bps")
mor_ict <- moran_df %>% filter(target == "Track_B_M3_ict_literacy_u_hat") %>% slice(1)
mor_ol  <- moran_df %>% filter(target == "Track_B_M3_online_learning_u_hat") %>% slice(1)

min_r812 <- m5_data %>% slice_min(weighted_ict_literacy_pct_2023, n = 1)
max_r812 <- m5_data %>% slice_max(weighted_ict_literacy_pct_2023, n = 1)

p5_a <- add_jabar_layers(ggplot(), df_m5, "weighted_ict_literacy_pct_2023") +
  scale_fill_gradientn(colours = c("#FFF7EC", "#FEE8C8", "#FDBB84", "#E34A33", "#990000"),
                       limits = c(20, 78), labels = function(x) paste0(x, "%"), name = "2023 R812 (%)") +
  labs(title = "a  Structured ICT learning R812 (2023)",
       subtitle = sprintf("Range: %.1f%% (%s) to %.1f%% (%s)",
                          min_r812$weighted_ict_literacy_pct_2023, gsub("KABUPATEN ", "Kab. ", min_r812$nama_wilayah),
                          max_r812$weighted_ict_literacy_pct_2023, gsub("KOTA ", "Kota ", max_r812$nama_wilayah))) +
  theme_q1_map(9.3) +
  guides(fill = guide_colorbar(barwidth = unit(5.0, "cm"), barheight = unit(0.30, "cm"), title.position = "top", title.hjust = 0.5))

p5_b <- add_jabar_layers(ggplot(), df_m5, "delta_r812") +
  scale_fill_gradient2(low = C_VERM, mid = "#F9FAFB", high = C_GREEN, midpoint = 0,
                       limits = c(-35, 15), labels = function(x) sprintf("%+d pp", x), name = "Change 2022 → 2023 (pp)") +
  labs(title = "b  Post-pandemic shift in R812 (2022 → 2023)",
       subtitle = "4 districts rose (green) vs. 23 districts declined (orange)") +
  theme_q1_map(9.3) +
  guides(fill = guide_colorbar(barwidth = unit(5.0, "cm"), barheight = unit(0.30, "cm"), title.position = "top", title.hjust = 0.5))

sig_pts <- m5_data %>% filter(sig_ict)
p5_c <- add_jabar_layers(ggplot(), df_m5, "or_ict") +
  geom_point(data = sig_pts, aes(x = centroid_lon, y = centroid_lat), shape = 8, size = 1.9, color = C_DARK) +
  scale_fill_gradient2(low = C_VERM, mid = "#F8FAFC", high = C_BLUE, midpoint = 1.0,
                       limits = c(0.45, 2.30), name = "M3 Residual OR exp(u₀ⱼ)") +
  labs(title = "c  M3 estimated district OR: Structured ICT (R812)",
       subtitle = sprintf("No sig. global spatial autocorr.: I = %.3f, p = %.3f (* = 95%% CI != 1)", mor_ict$moran_i, mor_ict$p_perm_2s)) +
  theme_q1_map(9.3) +
  guides(fill = guide_colorbar(barwidth = unit(5.0, "cm"), barheight = unit(0.30, "cm"), title.position = "top", title.hjust = 0.5))

# Panel d: Dual Moran Scatterplot (z vs Wz)
std_z <- function(v) (v - mean(v)) / sd(v)
z_ict <- std_z(m5_data$u_ict); wz_ict <- as.numeric(W %*% z_ict)
z_ol  <- std_z(m5_data$u_ol);  wz_ol  <- as.numeric(W %*% z_ol)

ms_df <- bind_rows(
  tibble(kode_bps = m5_data$kode_bps, nama = m5_data$nama_wilayah, z = z_ict, wz = wz_ict,
         outcome = sprintf("Structured ICT R812 (I = %.3f, p = %.3f)", mor_ict$moran_i, mor_ict$p_perm_2s)),
  tibble(kode_bps = m5_data$kode_bps, nama = m5_data$nama_wilayah, z = z_ol, wz = wz_ol,
         outcome = sprintf("Online Learning R811_H (I = %.3f, p = %.4f)", mor_ol$moran_i, mor_ol$p_perm_2s))
)
lbl_ms <- ms_df %>%
  filter(grepl("R812", outcome), kode_bps %in% c("3272", "3208", "3211", "3215")) %>%
  mutate(short = gsub("^KABUPATEN ", "Kab. ", gsub("^KOTA ", "Kota ", nama)))

p5_d <- ggplot(ms_df, aes(x = z, y = wz, color = outcome, linetype = outcome, shape = outcome)) +
  geom_hline(yintercept = 0, color = "#9CA3AF", linetype = "dotted") +
  geom_vline(xintercept = 0, color = "#9CA3AF", linetype = "dotted") +
  geom_point(size = 2.2, alpha = 0.88) +
  geom_smooth(method = "lm", se = FALSE, linewidth = 1.05) +
  geom_text(data = lbl_ms, aes(label = short), nudge_y = 0.14, size = 2.5, fontface = "bold", show.legend = FALSE) +
  annotate("text", x = 2.1, y = 1.45, label = "HH", size = 3.0, fontface = "bold", color = "#9CA3AF") +
  annotate("text", x = -2.1, y = -1.45, label = "LL", size = 3.0, fontface = "bold", color = "#9CA3AF") +
  annotate("text", x = 2.1, y = -1.45, label = "HL", size = 3.0, fontface = "bold", color = "#9CA3AF") +
  annotate("text", x = -2.1, y = 1.45, label = "LH", size = 3.0, fontface = "bold", color = "#9CA3AF") +
  scale_color_manual(values = c(C_VERM, C_BLUE)) +
  scale_linetype_manual(values = c("solid", "dashed")) +
  scale_shape_manual(values = c(17, 16)) +
  coord_cartesian(xlim = c(-2.3, 2.65)) +
  labs(title = "d  Dual Moran scatterplot (Queen spatial lag)",
       x = "Standardized District Random Intercept (z)", y = "Spatial Lag (Wz)",
       color = NULL, linetype = NULL, shape = NULL) +
  theme_minimal(base_size = 9.2) +
  theme(
    panel.grid.minor = element_blank(),
    legend.position = "bottom",
    legend.direction = "vertical",
    legend.text = element_text(size = 8.0, face = "bold"),
    plot.title = element_text(face = "bold", size = 9.9, color = C_DARK, hjust = 0),
    plot.background = element_rect(fill = "white", color = NA)
  )

fig5 <- (p5_a | p5_b) / (p5_c | p5_d) +
  plot_annotation(
    title = "District-Level Heterogeneity and Spatial Autocorrelation Diagnostics (West Java, 2022–2023)",
    caption = "Source: SUSENAS 2022–2023 (N = 14,063). Queen contiguity Global Moran's I (9,999 permutations, seed = 42).",
    theme = theme(
      plot.title = element_text(face = "bold", size = 12.6, color = C_DARK, hjust = 0),
      plot.caption = element_text(size = 8.0, color = C_SLATE, hjust = 0)
    )
  )

ggsave(file.path(FIG_DIR, "r_q1_fig5_spatial_diagnostics_moran.png"), fig5, width = 13.0, height = 9.6, dpi = 300, bg = "white")
cat("Saved r_q1_fig5_spatial_diagnostics_moran.png\n")

# ==============================================================================
# FIGURE 6: Upgraded Bivariate Choropleth Map (Dynamic r = 0.75)
# ==============================================================================
r_dyn <- cor(m5_data$weighted_pc_laptop_pct_2023, m5_data$weighted_ict_literacy_pct_2023)
biv_pal <- c(
  "1-1" = "#e8e8e8", "2-1" = "#ace4e4", "3-1" = "#5ac8c8",
  "1-2" = "#dfb0d6", "2-2" = "#a5add3", "3-2" = "#5698b9",
  "1-3" = "#be64ac", "2-3" = "#8c62aa", "3-3" = "#3b4994"
)

biv_df <- m5_data %>%
  mutate(
    pc_tertile  = ntile(weighted_pc_laptop_pct_2023, 3),
    ict_tertile = ntile(weighted_ict_literacy_pct_2023, 3),
    biv_class   = paste0(pc_tertile, "-", ict_tertile)
  )
df_m6 <- polys %>% left_join(biv_df %>% select(kode_bps, biv_class), by = "kode_bps")

callouts <- biv_df %>%
  filter(kode_bps %in% c("3272", "3273", "3215", "3212", "3211", "3208")) %>%
  mutate(
    short_lbl = case_when(
      kode_bps == "3272" ~ sprintf("Kota Sukabumi\nPC %.1f%% | R812 %.1f%%", weighted_pc_laptop_pct_2023, weighted_ict_literacy_pct_2023),
      kode_bps == "3273" ~ sprintf("Kota Bandung\nPC %.1f%% | R812 %.1f%%", weighted_pc_laptop_pct_2023, weighted_ict_literacy_pct_2023),
      kode_bps == "3215" ~ sprintf("Kab. Karawang\nPC %.1f%% | R812 %.1f%%", weighted_pc_laptop_pct_2023, weighted_ict_literacy_pct_2023),
      kode_bps == "3212" ~ sprintf("Kab. Indramayu\nPC %.1f%% | R812 %.1f%%", weighted_pc_laptop_pct_2023, weighted_ict_literacy_pct_2023),
      kode_bps == "3211" ~ sprintf("Kab. Sumedang\nPC %.1f%% | R812 %.1f%%", weighted_pc_laptop_pct_2023, weighted_ict_literacy_pct_2023),
      kode_bps == "3208" ~ sprintf("Kab. Kuningan\nPC %.1f%% | R812 %.1f%%", weighted_pc_laptop_pct_2023, weighted_ict_literacy_pct_2023)
    ),
    lbl_lon = c("3208"=108.66, "3211"=108.05, "3212"=108.30, "3215"=107.30, "3272"=106.54, "3273"=107.60)[kode_bps],
    lbl_lat = c("3208"=-7.42,  "3211"=-7.56,  "3212"=-6.02,  "3215"=-5.98,  "3272"=-6.05,  "3273"=-6.22)[kode_bps]
  )

p6_main <- add_jabar_layers(ggplot(), df_m6, "biv_class") +
  scale_fill_manual(values = biv_pal, guide = "none") +
  geom_segment(data = callouts, aes(x = centroid_lon, y = centroid_lat, xend = lbl_lon, yend = lbl_lat),
               color = "#1F2937", linewidth = 0.45) +
  geom_point(data = callouts, aes(x = centroid_lon, y = centroid_lat), size = 1.8, color = C_DARK) +
  geom_label(data = callouts, aes(x = lbl_lon, y = lbl_lat, label = short_lbl),
             size = 2.65, fontface = "bold", fill = alpha("white", 0.92), color = C_DARK,
             label.padding = unit(0.18, "lines"), label.r = unit(0.15, "lines"), linewidth = 0.25) +
  labs(
    title = "Bivariate Spatial Coupling: PC/Laptop Access vs. Structured ICT Learning (R812) in 2023",
    subtitle = sprintf("Tertile cross-classification across 27 West Java districts/cities (district-level Pearson r = %.2f)", r_dyn),
    caption = "Source: SUSENAS March 2023 (formal secondary students, n = 7,081). Dark indigo (3-3) = high PC & high R812; light grey (1-1) = low PC & low R812."
  ) +
  theme_q1_map(10.8) +
  theme(plot.title = element_text(size = 12.6, margin = margin(b = 3)),
        plot.subtitle = element_text(size = 9.5, margin = margin(b = 6)),
        plot.caption = element_text(size = 8.0, color = C_SLATE, hjust = 0))

leg_df <- expand.grid(x = 1:3, y = 1:3) %>% mutate(biv_class = paste0(x, "-", y))
p_leg <- ggplot(leg_df, aes(x = x, y = y, fill = biv_class)) +
  geom_tile(color = "white", linewidth = 0.6) +
  scale_fill_manual(values = biv_pal, guide = "none") +
  scale_x_continuous(breaks = 1:3, labels = c("Low", "Mid", "High"), expand = c(0, 0)) +
  scale_y_continuous(breaks = 1:3, labels = c("Low", "Mid", "High"), expand = c(0, 0)) +
  labs(x = "PC / Laptop Use →", y = "Structured ICT (R812) →") +
  coord_fixed() +
  theme_minimal(base_size = 7.8) +
  theme(panel.grid = element_blank(),
        axis.title = element_text(face = "bold", size = 7.8, color = C_DARK),
        axis.text = element_text(size = 7.0, color = C_SLATE),
        plot.background = element_rect(fill = alpha("white", 0.94), color = "#CBD5E1", linewidth = 0.4),
        plot.margin = margin(4, 5, 4, 5))

fig6 <- p6_main + inset_element(p_leg, left = 0.015, bottom = 0.04, right = 0.255, top = 0.36)
ggsave(file.path(FIG_DIR, "r_q1_fig6_bivariate_pc_r812.png"), fig6, width = 12.2, height = 7.4, dpi = 300, bg = "white")
cat(sprintf("Saved r_q1_fig6_bivariate_pc_r812.png (dynamic r = %.4f)\n", r_dyn))

# Stage all 5 Q1 figures to docs/figures/
for (f in c("r_q1_fig2_spatiotemporal_and_slope.png",
            "r_q1_fig3_dual_forest_plot.png",
            "r_q1_fig4_predicted_margins_combined.png",
            "r_q1_fig5_spatial_diagnostics_moran.png",
            "r_q1_fig6_bivariate_pc_r812.png")) {
  file.copy(file.path(FIG_DIR, f), file.path(DOCS_FIG_DIR, f), overwrite = TRUE)
}
cat("ALL 5 Q1 BENCHMARK R FIGURES GENERATED & STAGED.\n")
