# ==============================================================================
# Fase 4 (R Side-by-Side): Tabel Publikasi APA 7th & Visualisasi Model 300 DPI
#
# Ekspor ke `tables/` & `figures/`:
#   - r_table2_apa_track_a.{csv,md}
#   - r_table3_apa_track_b.{csv,md}
#   - r_predicted_margins_track_a.csv
#   - r_fig4_predicted_margins.png
#   - r_fig5_caterpillar_27_kabkota.png
# ==============================================================================

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(ggplot2)
  library(patchwork)
  library(survey)
})

get_script_dir <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  f <- grep("^--file=", args, value = TRUE)
  if (length(f) > 0) dirname(normalizePath(sub("^--file=", "", f[1]), winslash = "/")) else getwd()
}

SCRIPT_DIR <- get_script_dir()
PHASE3_R <- normalizePath(file.path(SCRIPT_DIR, "..", "..", "fase_03_modeling", "r"), winslash = "/")
source(file.path(PHASE3_R, "modeling_utils.R"))

REPO_ROOT <- find_repo_root(SCRIPT_DIR)
TABLES_DIR <- file.path(REPO_ROOT, "tables")
FIGURES_DIR <- file.path(REPO_ROOT, "figures")
dir.create(FIGURES_DIR, recursive = TRUE, showWarnings = FALSE)

OKABE_BLUE <- "#0072B2"
OKABE_SKY <- "#56B4E9"
OKABE_ORANGE <- "#E69F00"
OKABE_VERMILION <- "#D55E00"
OKABE_GREEN <- "#009E73"
SLATE_GREY <- "#6B7280"

canon_term <- function(x) {
  vapply(strsplit(as.character(x), ":"), function(p) paste(sort(p), collapse = ":"), character(1))
}

TERM_MAP <- c(
  "(Intercept)" = "Intercept",
  "age_c" = "Age (centered at 15)",
  "female" = "Female (ref: Male)",
  "school_tierSenior_General" = "School tier: Senior General (SMA/MA, ref: SMP)",
  "school_tierSenior_Vocational" = "School tier: Senior Vocational (SMK/MAK, ref: SMP)",
  "school_sectorSwasta" = "School sector: Private (ref: Public)",
  "has_kip" = "Has KIP social protection card",
  "has_pip" = "Received PIP cash scholarship",
  "device_tierNone" = "Device: No digital device (ref: Phone only)",
  "device_tierPC_Laptop_Tablet" = "Device: PC / Laptop / Tablet (ref: Phone only)",
  "internet_at_home" = "Internet access at home",
  "exp_quintile_f2" = "Expenditure Quintile 2 (ref: Q1 Poorest)",
  "exp_quintile_f3" = "Expenditure Quintile 3 (Middle)",
  "exp_quintile_f4" = "Expenditure Quintile 4",
  "exp_quintile_f5" = "Expenditure Quintile 5 (Richest)",
  "krt_edu_catNo_Primary" = "HH head education: < Primary (ref: Primary SD)",
  "krt_edu_catJunior_SMP" = "HH head education: Junior Secondary (SMP)",
  "krt_edu_catSenior_SMA_SMK" = "HH head education: Senior Secondary (SMA/SMK)",
  "krt_edu_catTertiary_Univ" = "HH head education: Tertiary / University",
  "krt_female" = "Female household head",
  "hh_size_c" = "Household size (centered at 4)",
  "r105_urban" = "Urban residence (ref: Rural)",
  "tipe_wilayahKOTA" = "Municipality: Kota (ref: Kabupaten)",
  "y2021" = "Wave 2021 (Peak PJJ, ref: 2020)",
  "y2022" = "Wave 2022 (Transition, ref: 2020)",
  "y2023" = "Wave 2023 (Post-pandemic)",
  "exp_quintile_c:y2021" = "Interaction: SES linear x Wave 2021",
  "exp_quintile_c:y2022" = "Interaction: SES linear x Wave 2022",
  "exp_quintile_c:y2023" = "Interaction: SES linear x Wave 2023",
  "exp_quintile_c:r105_urban" = "Interaction: SES linear x Urban",
  "has_computer_device:y2021" = "Interaction: PC/Laptop x Wave 2021",
  "has_computer_device:y2022" = "Interaction: PC/Laptop x Wave 2022",
  "has_computer_device:y2023" = "Interaction: PC/Laptop x Wave 2023"
)

fmt_or_ci <- function(row) {
  p <- as.numeric(row$p_value)
  st <- ifelse(is.na(p), "", ifelse(p < 0.001, "***", ifelse(p < 0.01, "**", ifelse(p < 0.05, "*", ""))))
  sprintf("%.2f [%.2f, %.2f]%s", row$or, row$ci_low, row$ci_high, st)
}

write_md_table <- function(df, path) {
  hdr <- paste0("| ", paste(names(df), collapse = " | "), " |")
  sep <- paste0("| ", paste(rep("---", ncol(df)), collapse = " | "), " |")
  rows <- apply(df, 1, function(r) paste0("| ", paste(r, collapse = " | "), " |"))
  writeLines(c(hdr, sep, rows), con = path, useBytes = TRUE)
}

build_apa_table <- function(coef_df, diag_df, model_cols) {
  canon_keys <- canon_term(names(TERM_MAP))
  names(TERM_MAP) <- canon_keys
  present <- unique(canon_term(coef_df$term[coef_df$model %in% vapply(model_cols, `[[`, "", 3)]))

  out_rows <- list()
  for (ck in canon_keys) {
    if (!(ck %in% present)) next
    rec <- list("Variable / Statistic" = unname(TERM_MAP[[ck]]))
    for (mc in model_cols) {
      sub <- coef_df[coef_df$model == mc[[3]], ]
      if (nzchar(mc[[2]]) && "outcome" %in% names(sub)) sub <- sub[sub$outcome == mc[[2]], ]
      idx <- which(canon_term(sub$term) == ck)
      rec[[mc[[1]]]] <- if (length(idx) > 0L) fmt_or_ci(sub[idx[1], ]) else "-"
    }
    out_rows[[length(out_rows) + 1L]] <- as.data.frame(rec, check.names = FALSE, stringsAsFactors = FALSE)
  }

  stat_names <- c(
    "Random variance tau^2", "ICC", "Median Odds Ratio (MOR)", "PCV vs Null (%)",
    "Conditional ROC-AUC", "AIC", "BIC", "Observations (N)"
  )
  for (sn in stat_names) {
    rec <- list("Variable / Statistic" = sn)
    for (mc in model_cols) {
      base_m <- sub("_SurveyGLM$", "", mc[[3]])
      ds <- diag_df[diag_df$model == base_m, ]
      if (nzchar(mc[[2]]) && "outcome" %in% names(ds)) ds <- ds[ds$outcome == mc[[2]], ]
      if (grepl("_SurveyGLM$", mc[[3]])) {
        rec[[mc[[1]]]] <- if (sn == "Observations (N)" && nrow(ds) > 0) format(ds$n[1], big.mark = ",") else "-"
      } else if (nrow(ds) > 0) {
        d <- ds[1, ]
        rec[[mc[[1]]]] <- switch(sn,
          "Random variance tau^2" = sprintf("%.4f", d$tau2),
          "ICC" = sprintf("%.4f", d$icc),
          "Median Odds Ratio (MOR)" = sprintf("%.3f", d$mor),
          "PCV vs Null (%)" = sprintf("%.1f%%", d$pcv_pct),
          "Conditional ROC-AUC" = sprintf("%.3f", d$auc_conditional),
          "AIC" = format(round(d$aic, 1), nsmall = 1, big.mark = ","),
          "BIC" = format(round(d$bic, 1), nsmall = 1, big.mark = ","),
          "Observations (N)" = format(d$n, big.mark = ",")
        )
      } else rec[[mc[[1]]]] <- "-"
    }
    out_rows[[length(out_rows) + 1L]] <- as.data.frame(rec, check.names = FALSE, stringsAsFactors = FALSE)
  }
  bind_rows(out_rows)
}

compute_gcomp_margins <- function(df_a) {
  fml <- online_learning ~ age_c + female + school_tier + has_kip + has_pip +
    device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c +
    r105_urban + tipe_wilayah + y2021 + y2022 + y2023 +
    exp_quintile_c:y2021 + exp_quintile_c:y2022 + exp_quintile_c:y2023 +
    exp_quintile_c:r105_urban +
    has_computer_device:y2021 + has_computer_device:y2022 + has_computer_device:y2023

  sv <- fit_design_survey_glm(df_a, fml)
  beta <- coef(sv$fit)
  vc <- vcov(sv$fit)
  trms <- delete.response(terms(sv$fit))
  w <- df_a$weind
  w_sum <- sum(w)

  pred_margin <- function(cf) {
    x_cf <- model.matrix(trms, data = cf)
    p_cf <- plogis(as.numeric(x_cf %*% beta))
    mean_p <- sum(w * p_cf) / w_sum
    grad <- as.numeric(colSums(x_cf * (w * p_cf * (1.0 - p_cf))) / w_sum)
    se_p <- sqrt(max(0.0, as.numeric(t(grad) %*% vc %*% grad)))
    c(est = mean_p * 100.0, se = se_p * 100.0)
  }

  rows <- list()
  years <- c(2020L, 2021L, 2022L, 2023L)
  ses_lbl <- c("1" = "Q1 (Poorest)", "3" = "Q3 (Middle)", "5" = "Q5 (Richest)")
  for (q in c("1", "3", "5")) {
    for (yr in years) {
      cf <- df_a %>% mutate(
        exp_quintile_f = factor(q, levels = c("1", "2", "3", "4", "5")),
        exp_quintile_c = as.numeric(q) - 3.0,
        y2021 = as.integer(yr == 2021L), y2022 = as.integer(yr == 2022L), y2023 = as.integer(yr == 2023L)
      )
      pr <- pred_margin(cf)
      rows[[length(rows) + 1L]] <- data.frame(
        panel = "SES_x_Wave", group = unname(ses_lbl[[q]]), tahun = yr,
        prob_pct = round(pr[["est"]], 2), se_pct = round(pr[["se"]], 3),
        ci_low = round(pr[["est"]] - 1.96 * pr[["se"]], 2),
        ci_high = round(pr[["est"]] + 1.96 * pr[["se"]], 2),
        stringsAsFactors = FALSE
      )
    }
  }

  dev_lbl <- c("PC_Laptop_Tablet" = "PC / Laptop / Tablet", "HP_Only" = "HP-Only")
  for (dev in c("PC_Laptop_Tablet", "HP_Only")) {
    for (yr in years) {
      cf <- df_a %>% mutate(
        device_tier = factor(dev, levels = c("HP_Only", "None", "PC_Laptop_Tablet")),
        has_computer_device = as.integer(dev == "PC_Laptop_Tablet"),
        y2021 = as.integer(yr == 2021L), y2022 = as.integer(yr == 2022L), y2023 = as.integer(yr == 2023L)
      )
      pr <- pred_margin(cf)
      rows[[length(rows) + 1L]] <- data.frame(
        panel = "Device_x_Wave", group = unname(dev_lbl[[dev]]), tahun = yr,
        prob_pct = round(pr[["est"]], 2), se_pct = round(pr[["se"]], 3),
        ci_low = round(pr[["est"]] - 1.96 * pr[["se"]], 2),
        ci_high = round(pr[["est"]] + 1.96 * pr[["se"]], 2),
        stringsAsFactors = FALSE
      )
    }
  }
  bind_rows(rows)
}

coef_a  <- read.csv(file.path(TABLES_DIR, "r_track_a_coef.csv"), stringsAsFactors = FALSE)
fit_a   <- read.csv(file.path(TABLES_DIR, "r_track_a_fit.csv"), stringsAsFactors = FALSE)
ranef_a <- read.csv(file.path(TABLES_DIR, "r_track_a_ranef.csv"), stringsAsFactors = FALSE)
coef_b  <- read.csv(file.path(TABLES_DIR, "r_track_b_coef.csv"), stringsAsFactors = FALSE)
fit_b   <- read.csv(file.path(TABLES_DIR, "r_track_b_fit.csv"), stringsAsFactors = FALSE)
ranef_b <- read.csv(file.path(TABLES_DIR, "r_track_b_ranef.csv"), stringsAsFactors = FALSE)
diag    <- read.csv(file.path(TABLES_DIR, "r_diagnostics_vif_auc.csv"), stringsAsFactors = FALSE)

t2 <- build_apa_table(coef_a, diag[diag$track == "A", ], list(
  list("M1 Student", "", "M1_Student_School"),
  list("M2 +Device/SES", "", "M2_Device_SES"),
  list("M3 +Context/Wave", "", "M3_Context_Wave"),
  list("M4 +Interactions", "", "M4_Interactions"),
  list("M4 Survey GLM", "", "M4_Interactions_SurveyGLM")
))
write.csv(t2, file.path(TABLES_DIR, "r_table2_apa_track_a.csv"), row.names = FALSE)
write_md_table(t2, file.path(TABLES_DIR, "r_table2_apa_track_a.md"))

t3 <- build_apa_table(coef_b, diag[diag$track == "B", ], list(
  list("ICT M3 GLMM", "ict_literacy", "M3_Context_Wave"),
  list("ICT M4 GLMM", "ict_literacy", "M4_Interactions"),
  list("ICT M3 SurveyGLM", "ict_literacy", "M3_Context_Wave_SurveyGLM"),
  list("OL M3 GLMM", "online_learning", "M3_Context_Wave"),
  list("OL M4 GLMM", "online_learning", "M4_Interactions"),
  list("OL M3 SurveyGLM", "online_learning", "M3_Context_Wave_SurveyGLM")
))
write.csv(t3, file.path(TABLES_DIR, "r_table3_apa_track_b.csv"), row.names = FALSE)
write_md_table(t3, file.path(TABLES_DIR, "r_table3_apa_track_b.md"))

df_a <- prepare_analytic_data("A")
df_marg <- compute_gcomp_margins(df_a)
write.csv(df_marg, file.path(TABLES_DIR, "r_predicted_margins_track_a.csv"), row.names = FALSE)

# Fig 4: Predicted Margins (ggplot2 + patchwork)
theme_pub <- theme_minimal(base_size = 11) +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    axis.line = element_line(color = "#374151"),
    plot.title = element_text(face = "bold", size = 11.5),
    legend.position = "top"
  )

p4a <- ggplot(df_marg %>% filter(panel == "SES_x_Wave"),
              aes(x = tahun, y = prob_pct, color = group, linetype = group, shape = group)) +
  geom_line(linewidth = 1.1) +
  geom_point(size = 2.8) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.12, linewidth = 0.8, linetype = "solid") +
  scale_color_manual(values = c("Q1 (Poorest)" = OKABE_VERMILION, "Q3 (Middle)" = OKABE_ORANGE, "Q5 (Richest)" = OKABE_BLUE)) +
  scale_linetype_manual(values = c("Q1 (Poorest)" = "dashed", "Q3 (Middle)" = "dotdash", "Q5 (Richest)" = "solid")) +
  scale_shape_manual(values = c("Q1 (Poorest)" = 16, "Q3 (Middle)" = 15, "Q5 (Richest)" = 17)) +
  scale_y_continuous(limits = c(0, 98)) +
  labs(title = "A. SES Quintile x Wave Marginal Margins (R)", x = "Survey Wave",
       y = "Predicted Probability of Online Learning (%)", color = NULL, linetype = NULL, shape = NULL) +
  theme_pub

p4b_df <- df_marg %>% filter(panel == "Device_x_Wave") %>%
  mutate(v_off = ifelse(group == "PC / Laptop / Tablet", 5.8, -5.5))
p4b <- ggplot(p4b_df, aes(x = tahun, y = prob_pct, color = group, linetype = group, shape = group)) +
  geom_line(linewidth = 1.1) +
  geom_point(size = 2.8) +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.12, linewidth = 0.8, linetype = "solid") +
  geom_text(aes(y = prob_pct + v_off, label = sprintf("%.1f%%", prob_pct)), size = 3.1, fontface = "bold", show.legend = FALSE) +
  scale_color_manual(values = c("PC / Laptop / Tablet" = OKABE_GREEN, "HP-Only" = OKABE_SKY)) +
  scale_linetype_manual(values = c("PC / Laptop / Tablet" = "solid", "HP-Only" = "dashed")) +
  scale_shape_manual(values = c("PC / Laptop / Tablet" = 17, "HP-Only" = 16)) +
  scale_y_continuous(limits = c(0, 98)) +
  labs(title = "B. Device Access x Wave Marginal Margins (R)", x = "Survey Wave", y = NULL,
       color = NULL, linetype = NULL, shape = NULL) +
  theme_pub

fig4 <- (p4a | p4b) + plot_annotation(
  title = "Predicted Probabilities of Online Learning (Track A, R survey::svyglm G-Computation)",
  theme = theme(plot.title = element_text(face = "bold", size = 13, hjust = 0.5))
)
ggsave(file.path(FIGURES_DIR, "r_fig4_predicted_margins.png"), fig4, width = 13.5, height = 5.4, dpi = 300, bg = "white")

# Fig 5: Caterpillar Plot 27 Kab/Kota
con <- dbConnect(RSQLite::SQLite(), file.path(REPO_ROOT, "data", "master_j2_t1_digital_learning.sqlite"))
dim_w <- dbGetQuery(con, "SELECT kode_bps, nama_wilayah_std FROM dim_wilayah")
dbDisconnect(con)

prep_cat <- function(rdf) {
  rdf %>%
    mutate(kode_bps = as.character(kode_bps)) %>%
    left_join(dim_w %>% mutate(kode_bps = as.character(kode_bps)), by = "kode_bps") %>%
    mutate(status = case_when(
      ci_low > 1.0 ~ "Overperforming (CI > 1)",
      ci_high < 1.0 ~ "Lagging (CI < 1)",
      TRUE ~ "Average (CI crosses 1)"
    )) %>%
    arrange(or_cluster) %>%
    mutate(wil_f = factor(nama_wilayah_std, levels = nama_wilayah_std))
}

ra <- prep_cat(ranef_a %>% filter(model == "M3_Context_Wave"))
fa <- fit_a %>% filter(model == "M3_Context_Wave") %>% slice(1)
rb <- prep_cat(ranef_b %>% filter(outcome == "ict_literacy", model == "M3_Context_Wave"))
fb <- fit_b %>% filter(outcome == "ict_literacy", model == "M3_Context_Wave") %>% slice(1)

cat_pal <- c("Overperforming (CI > 1)" = OKABE_GREEN, "Average (CI crosses 1)" = SLATE_GREY, "Lagging (CI < 1)" = OKABE_VERMILION)

mk_cat_plot <- function(d, ttl) {
  ggplot(d, aes(x = or_cluster, y = wil_f, color = status)) +
    geom_vline(xintercept = 1.0, linetype = "dashed", color = "#111827") +
    geom_errorbar(aes(xmin = ci_low, xmax = ci_high), orientation = "y", width = 0.25, linewidth = 0.75) +
    geom_point(size = 2.2) +
    scale_color_manual(values = cat_pal) +
    labs(title = ttl, x = "Cluster Residual Odds Ratio (exp(u_j), 95% CI)", y = NULL, color = NULL) +
    theme_minimal(base_size = 9.5) +
    theme(panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
          axis.line.x = element_line(color = "#374151"),
          plot.title = element_text(face = "bold", size = 10.5))
}

p5a <- mk_cat_plot(ra, sprintf("A. Track A Online Learning 2020-23 (ICC=%.3f, MOR=%.2f)", fa$icc, fa$mor))
p5b <- mk_cat_plot(rb, sprintf("B. Track B Structured ICT Learning R812 2022-23 (ICC=%.3f, MOR=%.2f)", fb$icc, fb$mor))

fig5 <- (p5a | p5b) + plot_layout(guides = "collect") + plot_annotation(
  title = "Between-District Residual Heterogeneity Across 27 West Java Districts/Cities (M3 Random Intercepts, R)",
  theme = theme(plot.title = element_text(face = "bold", size = 12.2, hjust = 0.5))
) & theme(legend.position = "bottom")
ggsave(file.path(FIGURES_DIR, "r_fig5_caterpillar_27_kabkota.png"), fig5, width = 14.5, height = 8.2, dpi = 300, bg = "white")

cat("=== R PHASE 4 APA TABLES & FIGURES GENERATED ===\n")
cat("Table 2 rows:", nrow(t2), "| Table 3 rows:", nrow(t3), "\n")
print(df_marg)
