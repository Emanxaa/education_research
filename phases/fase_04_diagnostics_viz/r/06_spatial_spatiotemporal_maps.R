# ==============================================================================
# Pure-R Spatial & Spatio-Temporal Cartography (300 DPI, Zero Blocked DLLs)
# Uses `jsonlite` + `ggplot2` + `patchwork` + `scales` (no `sf` / `spdep` DLLs).
# Outputs in `figures/`:
#   1. r_map1_spatiotemporal_online_learning_2020_2023.png (4-wave small multiples)
#   2. r_map2_structured_ict_and_residuals.png (2x2 spatial diagnostic quartet)
#   3. r_map3_bivariate_pc_vs_r812_2023.png (3x3 bivariate PC vs R812 map)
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

# ---- 1. Pure-R GeoJSON Polygon Parser (handles Polygon & MultiPolygon) ----
parse_geojson_polygons <- function(geojson_path) {
  gj <- fromJSON(geojson_path, simplifyVector = FALSE)
  poly_rows <- list()
  meta_rows <- list()
  k <- 1L
  for (feat in gj$features) {
    pr <- feat$properties
    kb <- as.character(pr$kode_bps)
    tp <- as.character(pr$tipe_wilayah)
    nm <- as.character(pr$nama_wilayah)
    clon <- as.numeric(pr$centroid_lon)
    clat <- as.numeric(pr$centroid_lat)
    meta_rows[[length(meta_rows) + 1L]] <- data.frame(
      kode_bps = kb, tipe_wilayah = tp, nama_wilayah = nm,
      centroid_lon = clon, centroid_lat = clat, stringsAsFactors = FALSE
    )
    gtype <- feat$geometry$type
    coords <- feat$geometry$coordinates
    parts <- if (gtype == "Polygon") list(coords) else coords
    for (p_i in seq_along(parts)) {
      rings <- parts[[p_i]]
      # Outer ring (ring 1)
      ring1 <- rings[[1]]
      n_pts <- length(ring1)
      lons <- vapply(ring1, function(pt) as.numeric(pt[[1]]), numeric(1))
      lats <- vapply(ring1, function(pt) as.numeric(pt[[2]]), numeric(1))
      poly_rows[[k]] <- data.frame(
        kode_bps = rep(kb, n_pts),
        tipe_wilayah = rep(tp, n_pts),
        poly_id = rep(paste(kb, p_i, "1", sep = "_"), n_pts),
        order = seq_len(n_pts),
        lon = lons,
        lat = lats,
        stringsAsFactors = FALSE
      )
      k <- k + 1L
    }
  }
  list(polys = bind_rows(poly_rows), meta = bind_rows(meta_rows))
}

geo <- parse_geojson_polygons(file.path(REPO_ROOT, "config", "jabar_27_kabkota.geojson"))
polys <- geo$polys
meta <- geo$meta
stopifnot(nrow(meta) == 27L)

# Load empirical tables
agg <- read_csv(file.path(REPO_ROOT, "data", "agg_kabkota_wave_summary.csv"), show_col_types = FALSE) %>%
  mutate(kode_bps = as.character(kode_bps))
ranef_b <- read_csv(file.path(REPO_ROOT, "tables", "r_track_b_ranef.csv"), show_col_types = FALSE) %>%
  mutate(kode_bps = as.character(kode_bps))
moran_df <- read_csv(file.path(REPO_ROOT, "tables", "r_spatial_moran_i.csv"), show_col_types = FALSE)

stopifnot(all(meta$kode_bps %in% unique(agg$kode_bps)))

theme_map <- function(base_size = 10.5) {
  theme_void(base_size = base_size) +
    theme(
      plot.background = element_rect(fill = "white", color = NA),
      panel.background = element_rect(fill = "#F8FAFC", color = "#E2E8F0", linewidth = 0.5),
      plot.title = element_text(face = "bold", size = base_size + 1, color = "#111827", hjust = 0.5, margin = margin(b = 4)),
      plot.subtitle = element_text(size = base_size - 1.2, color = "#4B5563", hjust = 0.5, margin = margin(b = 6)),
      plot.caption = element_text(size = base_size - 2, color = "#6B7280", hjust = 0.5, margin = margin(t = 6)),
      legend.position = "bottom",
      legend.title = element_text(size = base_size - 1, face = "bold", color = "#1F2937"),
      legend.text = element_text(size = base_size - 1.5, color = "#374151"),
      plot.margin = margin(6, 6, 6, 6)
    )
}

# Helper to plot Kabupaten first, then Kota enclaves on top
add_jabar_layers <- function(p, df_joined, fill_col) {
  kab <- df_joined %>% filter(tipe_wilayah == "KABUPATEN")
  kot <- df_joined %>% filter(tipe_wilayah == "KOTA")
  p +
    geom_polygon(data = kab, aes(x = lon, y = lat, group = poly_id, fill = .data[[fill_col]]),
                 color = "#334155", linewidth = 0.28) +
    geom_polygon(data = kot, aes(x = lon, y = lat, group = poly_id, fill = .data[[fill_col]]),
                 color = "#0F172A", linewidth = 0.48) +
    coord_quickmap(xlim = c(106.32, 108.90), ylim = c(-7.86, -5.88), expand = FALSE)
}

# ==============================================================================
# MAP 1: Spatio-Temporal Small Multiples (Online Learning 2020-2023)
# ==============================================================================
wave_titles <- c(
  "2020" = "2020: Early Pandemic (55.5%)",
  "2021" = "2021: Remote Peak (81.1%)",
  "2022" = "2022: Reopening Transition (66.0%)",
  "2023" = "2023: Post-Pandemic Drop (34.8%)"
)

m1_panels <- lapply(c(2020L, 2021L, 2022L, 2023L), function(yr) {
  d_yr <- agg %>% filter(tahun == yr) %>% select(kode_bps, weighted_online_learning_pct)
  df_j <- polys %>% left_join(d_yr, by = "kode_bps")
  p <- ggplot()
  p <- add_jabar_layers(p, df_j, "weighted_online_learning_pct") +
    scale_fill_gradientn(
      colours = c("#F7FBFF", "#C6DBEF", "#6BAED6", "#2171B5", "#08306B"),
      limits = c(18, 95),
      breaks = c(20, 40, 60, 80, 95),
      labels = function(x) paste0(x, "%"),
      name = "Weighted Online Learning Participation (%)"
    ) +
    labs(title = wave_titles[[as.character(yr)]]) +
    theme_map(10.5) +
    guides(fill = guide_colorbar(barwidth = unit(10, "cm"), barheight = unit(0.38, "cm"), title.position = "top", title.hjust = 0.5))
  p
})

map1 <- (m1_panels[[1]] | m1_panels[[2]]) / (m1_panels[[3]] | m1_panels[[4]]) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Spatio-Temporal Evolution of Online Learning Participation Across West Java (2020–2023)",
    subtitle = "Survey-weighted formal secondary student participation across 27 Kabupaten/Kota (SUSENAS March waves, N = 28,556)",
    caption = "Source: BPS RI SUSENAS 2020–2023 (Enclave Kota borders highlighted). Note: R811_B (2020–2021) shifted to R811_H (2022–2023).",
    theme = theme(
      plot.title = element_text(face = "bold", size = 13.2, hjust = 0.5, color = "#111827"),
      plot.subtitle = element_text(size = 9.8, hjust = 0.5, color = "#4B5563"),
      plot.caption = element_text(size = 8.2, hjust = 0.5, color = "#6B7280")
    )
  ) & theme(legend.position = "bottom")

ggsave(file.path(FIG_DIR, "r_map1_spatiotemporal_online_learning_2020_2023.png"), map1, width = 12.8, height = 8.8, dpi = 300, bg = "white")
cat("Saved r_map1_spatiotemporal_online_learning_2020_2023.png\n")

# ==============================================================================
# MAP 2: 2x2 Spatial Diagnostic Quartet (Track B: R812 & Residuals)
# ==============================================================================
agg_22_23 <- agg %>%
  filter(tahun %in% c(2022L, 2023L)) %>%
  select(tahun, kode_bps, weighted_ict_literacy_pct, weighted_pc_laptop_pct) %>%
  pivot_wider(names_from = tahun, values_from = c(weighted_ict_literacy_pct, weighted_pc_laptop_pct)) %>%
  mutate(delta_r812 = weighted_ict_literacy_pct_2023 - weighted_ict_literacy_pct_2022)

rb_ict <- ranef_b %>% filter(model == "M3_Context_Wave", outcome == "ict_literacy") %>% select(kode_bps, or_ict = or_cluster)
rb_ol  <- ranef_b %>% filter(model == "M3_Context_Wave", outcome == "online_learning") %>% select(kode_bps, or_ol = or_cluster)

m2_data <- meta %>%
  left_join(agg_22_23, by = "kode_bps") %>%
  left_join(rb_ict, by = "kode_bps") %>%
  left_join(rb_ol, by = "kode_bps")

df_m2 <- polys %>% left_join(m2_data %>% select(kode_bps, weighted_ict_literacy_pct_2023, delta_r812, or_ict, or_ol), by = "kode_bps")

mor_ict <- moran_df %>% filter(target == "Track_B_M3_ict_literacy_u_hat") %>% slice(1)
mor_ol  <- moran_df %>% filter(target == "Track_B_M3_online_learning_u_hat") %>% slice(1)

p2_a <- add_jabar_layers(ggplot(), df_m2, "weighted_ict_literacy_pct_2023") +
  scale_fill_gradientn(
    colours = c("#FFF7EC", "#FEE8C8", "#FDBB84", "#E34A33", "#990000"),
    limits = c(20, 78), labels = function(x) paste0(x, "%"), name = "2023 R812 (%)"
  ) +
  labs(title = "A. Structured ICT Learning R812 (2023)",
       subtitle = "Range: 21.8% (Kab. Karawang) to 75.4% (Kota Sukabumi)") +
  theme_map(9.6) +
  guides(fill = guide_colorbar(barwidth = unit(5.2, "cm"), barheight = unit(0.32, "cm"), title.position = "top", title.hjust = 0.5))

p2_b <- add_jabar_layers(ggplot(), df_m2, "delta_r812") +
  scale_fill_gradient2(
    low = "#D55E00", mid = "#F9FAFB", high = "#009E73", midpoint = 0,
    limits = c(-35, 15), labels = function(x) sprintf("%+d pp", x), name = "Change 2022 → 2023 (pp)"
  ) +
  labs(title = "B. Post-Pandemic Shift in R812 (2022 → 2023)",
       subtitle = "4 districts rose (green) vs. 23 districts declined (orange)") +
  theme_map(9.6) +
  guides(fill = guide_colorbar(barwidth = unit(5.2, "cm"), barheight = unit(0.32, "cm"), title.position = "top", title.hjust = 0.5))

p2_c <- add_jabar_layers(ggplot(), df_m2, "or_ict") +
  scale_fill_gradient2(
    low = "#D55E00", mid = "#F8FAFC", high = "#0072B2", midpoint = 1.0,
    limits = c(0.45, 2.30), name = "Residual OR exp(u₀ⱼ)"
  ) +
  labs(title = "C. M3 Residual OR: Structured ICT (R812)",
       subtitle = sprintf("Idiosyncratic: Moran's I = %.3f, p = %.3f (NS)", mor_ict$moran_i, mor_ict$p_perm_2s)) +
  theme_map(9.6) +
  guides(fill = guide_colorbar(barwidth = unit(5.2, "cm"), barheight = unit(0.32, "cm"), title.position = "top", title.hjust = 0.5))

p2_d <- add_jabar_layers(ggplot(), df_m2, "or_ol") +
  scale_fill_gradient2(
    low = "#D55E00", mid = "#F8FAFC", high = "#0072B2", midpoint = 1.0,
    limits = c(0.60, 1.55), name = "Residual OR exp(u₀ⱼ)"
  ) +
  labs(title = "D. M3 Residual OR: Online Learning (R811_H)",
       subtitle = sprintf("Spatially Clustered: Moran's I = %.3f, p = %.4f", mor_ol$moran_i, mor_ol$p_perm_2s)) +
  theme_map(9.6) +
  guides(fill = guide_colorbar(barwidth = unit(5.2, "cm"), barheight = unit(0.32, "cm"), title.position = "top", title.hjust = 0.5))

map2 <- (p2_a | p2_b) / (p2_c | p2_d) +
  plot_annotation(
    title = "Spatial Diagnostics Across 27 Districts/Cities of West Java (Track B, 2022–2023)",
    caption = "Source: SUSENAS 2022–2023 (N = 14,063). Moran's I computed via Queen contiguity (9,999 permutations, seed = 42).",
    theme = theme(
      plot.title = element_text(face = "bold", size = 13.0, hjust = 0.5, color = "#111827"),
      plot.caption = element_text(size = 8.2, hjust = 0.5, color = "#6B7280")
    )
  )

ggsave(file.path(FIG_DIR, "r_map2_structured_ict_and_residuals.png"), map2, width = 12.8, height = 9.2, dpi = 300, bg = "white")
cat("Saved r_map2_structured_ict_and_residuals.png\n")

# ==============================================================================
# MAP 3: Bivariate Choropleth Map (PC/Laptop Access % vs R812 % in 2023)
# ==============================================================================
biv_pal <- c(
  "1-1" = "#e8e8e8", "2-1" = "#ace4e4", "3-1" = "#5ac8c8",
  "1-2" = "#dfb0d6", "2-2" = "#a5add3", "3-2" = "#5698b9",
  "1-3" = "#be64ac", "2-3" = "#8c62aa", "3-3" = "#3b4994"
)

biv_df <- m2_data %>%
  mutate(
    pc_tertile  = ntile(weighted_pc_laptop_pct_2023, 3),
    ict_tertile = ntile(weighted_ict_literacy_pct_2023, 3),
    biv_class   = paste0(pc_tertile, "-", ict_tertile)
  )

df_m3 <- polys %>% left_join(biv_df %>% select(kode_bps, biv_class), by = "kode_bps")

# 6 key illustrative districts with clean nudged callout positions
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
    lbl_lon = case_when(
      kode_bps == "3272" ~ 106.54,
      kode_bps == "3273" ~ 107.60,
      kode_bps == "3215" ~ 107.30,
      kode_bps == "3212" ~ 108.30,
      kode_bps == "3211" ~ 108.05,
      kode_bps == "3208" ~ 108.66
    ),
    lbl_lat = case_when(
      kode_bps == "3272" ~ -6.05,
      kode_bps == "3273" ~ -6.22,
      kode_bps == "3215" ~ -5.98,
      kode_bps == "3212" ~ -6.02,
      kode_bps == "3211" ~ -7.56,
      kode_bps == "3208" ~ -7.42
    )
  )

p_main <- add_jabar_layers(ggplot(), df_m3, "biv_class") +
  scale_fill_manual(values = biv_pal, guide = "none") +
  geom_segment(data = callouts, aes(x = centroid_lon, y = centroid_lat, xend = lbl_lon, yend = lbl_lat),
               color = "#1F2937", linewidth = 0.45, linetype = "solid") +
  geom_point(data = callouts, aes(x = centroid_lon, y = centroid_lat), size = 1.8, color = "#111827") +
  geom_label(data = callouts, aes(x = lbl_lon, y = lbl_lat, label = short_lbl),
             size = 2.65, fontface = "bold", fill = alpha("white", 0.90), color = "#111827",
             label.padding = unit(0.18, "lines"), label.r = unit(0.15, "lines"), linewidth = 0.25) +
  labs(
    title = "Bivariate Spatial Coupling: PC/Laptop Access vs. Structured ICT Learning (R812) in 2023",
    subtitle = "Tertile cross-classification across 27 West Java districts/cities (district-level Pearson r = 0.72)",
    caption = "Source: SUSENAS March 2023 (West Java formal secondary students, n = 7,081). Dark indigo (3-3) = high PC & high R812; light grey (1-1) = low PC & low R812."
  ) +
  theme_map(11.0) +
  theme(
    plot.title = element_text(size = 13.0, margin = margin(b = 3)),
    plot.subtitle = element_text(size = 9.8, margin = margin(b = 6))
  )

# 3x3 Bivariate Legend Inset
leg_df <- expand.grid(x = 1:3, y = 1:3) %>%
  mutate(biv_class = paste0(x, "-", y))
p_leg <- ggplot(leg_df, aes(x = x, y = y, fill = biv_class)) +
  geom_tile(color = "white", linewidth = 0.6) +
  scale_fill_manual(values = biv_pal, guide = "none") +
  scale_x_continuous(breaks = 1:3, labels = c("Low", "Mid", "High"), expand = c(0, 0)) +
  scale_y_continuous(breaks = 1:3, labels = c("Low", "Mid", "High"), expand = c(0, 0)) +
  labs(x = "PC / Laptop Use →", y = "Structured ICT (R812) →") +
  coord_fixed() +
  theme_minimal(base_size = 7.8) +
  theme(
    panel.grid = element_blank(),
    axis.title = element_text(face = "bold", size = 7.8, color = "#111827"),
    axis.text = element_text(size = 7.0, color = "#374151"),
    plot.background = element_rect(fill = alpha("white", 0.92), color = "#CBD5E1", linewidth = 0.4),
    plot.margin = margin(4, 5, 4, 5)
  )

map3 <- p_main + inset_element(p_leg, left = 0.015, bottom = 0.04, right = 0.255, top = 0.36)
ggsave(file.path(FIG_DIR, "r_map3_bivariate_pc_vs_r812_2023.png"), map3, width = 12.2, height = 7.4, dpi = 300, bg = "white")
cat("Saved r_map3_bivariate_pc_vs_r812_2023.png\n")

# Copy all 3 maps to docs/figures/
for (f in c("r_map1_spatiotemporal_online_learning_2020_2023.png",
            "r_map2_structured_ict_and_residuals.png",
            "r_map3_bivariate_pc_vs_r812_2023.png")) {
  file.copy(file.path(FIG_DIR, f), file.path(DOCS_FIG_DIR, f), overwrite = TRUE)
}
cat("ALL 3 R SPATIAL/SPATIOTEMPORAL MAPS GENERATED & STAGED.\n")
