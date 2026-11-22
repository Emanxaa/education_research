# Arsitektur 5 Fase Penelitian (`Python ↔ R` Side-by-Side)

Direktori `phases/` menyusun seluruh siklus penelitian **`J2-T1` (*Digital Learning Divide among Secondary Students in West Java, SUSENAS 2020–2023*)** ke dalam **5 fase berurutan**. Setiap fase memisahkan implementasi **Python** (`python/`) dan **R** (`r/`) secara sejajar (*side-by-side*), lengkap dengan pemandu lintas-bahasa agar peneliti maupun *reviewer* dapat mengaudit replikasi numerik di kedua ekosistem.

---

## Peta Fase & Pemetaan Skrip Lintas Bahasa

| Fase | Tujuan Utama | Skrip Python (`python/`) | Skrip R (`r/`) | Dokumentasi |
| :--- | :--- | :--- | :--- | :--- |
| **Fase 1** | Rekayasa Data, *Crosswalk* `2020–2023`, Bobot Carle (2009), & 16 QA Audit | [`01_build_master_db.py`](fase_01_data_engineering/python/01_build_master_db.py)<br>[`02_verify_master_db.py`](fase_01_data_engineering/python/02_verify_master_db.py) | [`01_build_master_db.R`](fase_01_data_engineering/r/01_build_master_db.R)<br>[`02_verify_master_db.R`](fase_01_data_engineering/r/02_verify_master_db.R) | [`fase_01/README.md`](fase_01_data_engineering/README.md) |
| **Fase 2** | EDA Terboboti Survei Kompleks (TSL *Strata × PSU*), Tabel 1, & Uji Wald | [`survey_utils.py`](fase_02_eda/python/survey_utils.py)<br>[`01_eda_survey_weighted.ipynb`](fase_02_eda/python/01_eda_survey_weighted.ipynb) | [`survey_utils.R`](fase_02_eda/r/survey_utils.R)<br>[`01_eda_survey_weighted.R`](fase_02_eda/r/01_eda_survey_weighted.R) | [`fase_02/README.md`](fase_02_eda/README.md) |
| **Fase 3** | Regresi Logistik Multilevel 2-Level (`M0–M4`) + Benchmark Survei Kompleks | [`modeling_utils.py`](fase_03_modeling/python/modeling_utils.py)<br>[`01_track_a_multilevel.py`](fase_03_modeling/python/01_track_a_multilevel.py)<br>[`02_track_b_ict_literacy.py`](fase_03_modeling/python/02_track_b_ict_literacy.py) | [`modeling_utils.R`](fase_03_modeling/r/modeling_utils.R)<br>[`01_track_a_multilevel.R`](fase_03_modeling/r/01_track_a_multilevel.R)<br>[`02_track_b_ict_literacy.R`](fase_03_modeling/r/02_track_b_ict_literacy.R) | [`fase_03/README.md`](fase_03_modeling/README.md) |
| **Fase 4** | Uji Diagnostik (`VIF`, `ROC-AUC`), 4 Uji Sensitivitas, Tabel APA 7th, & Visualisasi | [`01_diagnostics_sensitivity.py`](fase_04_diagnostics_viz/python/01_diagnostics_sensitivity.py)<br>[`02_apa_tables_figures.py`](fase_04_diagnostics_viz/python/02_apa_tables_figures.py) | [`01_diagnostics_sensitivity.R`](fase_04_diagnostics_viz/r/01_diagnostics_sensitivity.R)<br>[`02_apa_tables_figures.R`](fase_04_diagnostics_viz/r/02_apa_tables_figures.R) | [`fase_04/README.md`](fase_04_diagnostics_viz/README.md) |
| **Fase 5** | Audit Prapenerbitan Naskah (*Informatics in Education*), Paritas `Py↔R`, DOI & Lint Kausal | [`01_manuscript_qa_audit.py`](fase_05_manuscript_audit/python/01_manuscript_qa_audit.py) | [`01_manuscript_qa_audit.R`](fase_05_manuscript_audit/r/01_manuscript_qa_audit.R) | [`fase_05/README.md`](fase_05_manuscript_audit/README.md) |

---

## Kamus Padanan Statistik & Komputasi (`Python ↔ R`)

| Konsep Metodologis | Implementasi Python | Implementasi R | Catatan Paritas |
| :--- | :--- | :--- | :--- |
| **Survey Mean & Design SE** | Taylor Series Linearization (`survey_utils.svy_mean_ci`) | `survey::svydesign(nest=TRUE)` + `svymean` / `svyciprop` | Titik estimasi & SE identik (`0.000` pp) |
| **Population-Average Survey GLM** | `statsmodels.genmod.GLM` + PSU Huber-White sandwich (`fit_cluster_survey_glm`) | `survey::svyglm(..., family = quasibinomial())` | Koefisien $\hat{\beta}$ & OR identik (`max |Δβ| < 10⁻⁵`) |
| **2-Level Random Intercept GLMM** | Adaptive Gauss-Hermite / GHQ MLE + bobot Carle (`weind_norm_kab`) | `mgcv::gam(..., s(kode_bps, bs="re"), method="REML")` (atau `lme4::glmer` bila diizinkan) | Estimator ML (Python) vs REML (R) |
| **Goodness-of-Fit & Collinearity** | `patsy` VIF matriks korelasi & Mann-Whitney Rank ROC-AUC | `car::vif` + VIF korelasi eksak & Rank-Sum ROC-AUC (tanpa DLL eksternal) | Identik hingga toleransi mesin |
| **Standar Visualisasi 300 DPI** | `matplotlib` + palet Okabe-Ito aman buta warna | `ggplot2` + `patchwork` + palet Okabe-Ito | Output berawalan `py_*` & `r_*` |
