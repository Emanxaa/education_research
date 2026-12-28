# Project State — `J2-T1` (`education_research`)

**Terakhir Diperbarui:** `2026-12-28`  
**Direktori Aktif:** `education_research` (tersinkronisasi dengan paket data lokal `../data_penelitian_1`)  
**Repositori GitHub:** https://github.com/Emanxaa/education_research (`branch: main`, base commit `db8b528`)  
**Target Jurnal:** *Informatics in Education* (*Scopus Q1 Education / Q2 CS, Diamond Open Access Rp 0*)

---

## Status Fase Saat Ini

| Fase | Status | Ringkasan Hasil Terverifikasi (`Python` & `R` Side-by-Side) |
| :--- | :---: | :--- |
| **Fase 1: Data Engineering & QA (`16/16 PASS`)** | Selesai | [`phases/fase_01_data_engineering/`](phases/fase_01_data_engineering/README.md) + wrapper [`build_master_db.py`](build_master_db.py) & [`01_build_master_db.R`](phases/fase_01_data_engineering/r/01_build_master_db.R); lossless 1:1 HH join, konservasi bobot `0.024 jiwa`, paritas SQLite vs R `0.0 pp`. |
| **Fase 2: Survey-Weighted EDA (`TSL Strata x PSU`)** | Selesai | [`phases/fase_02_eda/`](phases/fase_02_eda/README.md): notebook Python + [`01_eda_survey_weighted.R`](phases/fase_02_eda/r/01_eda_survey_weighted.R); paritas Tabel 1 (`72` baris) & Uji Wald (`26` baris) `0.000 pp`; figur 300 DPI `eda_fig0..3` & `r_eda_fig1..3`. |
| **Fase 3: Pemodelan Multilevel (`M0–M4`)** | Selesai | [`phases/fase_03_modeling/`](phases/fase_03_modeling/README.md): seluruh 15 model (Track A + Track B `ict_literacy` & `online_learning`, Python **AGHQ-15** & R `mgcv::gam` REML + benchmark `ClusterGLM`/`survey::svyglm`) konvergen (`max |Δβ| SurveyGLM = 0.00000`). |
| **Fase 4: Diagnostik, 4 Sensitivitas & Visual APA 7th** | Selesai | [`phases/fase_04_diagnostics_viz/`](phases/fase_04_diagnostics_viz/README.md): `max_vif M1–M3 = 2.634 < 5`, `ROC-AUC`, `4` uji sensitivitas `S1–S4`, Tabel 2–3 APA 7th (`py_*`/`r_*`), & 300 DPI `fig4` G-computation margins + `fig5` caterpillar `27` Kab/Kota. |
| **Fase 5: Audit Prapenerbitan & Drafting Naskah** | **Draf & Audit `--strict` R Selesai** | Draf IMRaD [`manuscript/draft_j2_t1.md`](manuscript/draft_j2_t1.md) & [`manuscript/reviewer_audit.md`](manuscript/reviewer_audit.md) (`8.8–9.2/10`) telah disusun bersama [`research/literature-map.md`](research/literature-map.md) (`28` DOI) dan [`notebooks/r_full_pipeline_j2_t1.qmd`](notebooks/r_full_pipeline_j2_t1.qmd); [`01_manuscript_qa_audit.R --strict`](phases/fase_05_manuscript_audit/r/01_manuscript_qa_audit.R) lolos (`QA1–QA5 PASS`, `exit 0`). |

---

## Ringkasan Lingkungan & Integritas Lokal
- **Python (`.venv`):** `python 3.12` via `uv` (`numpy`, `pandas`, `pydantic`, `scipy`, `statsmodels 0.15.0`, `matplotlib`, `seaborn`, `ipykernel`, `nbformat`, `nbclient`), kernel `research1-j2t1`.
- **R (`4.6.1`):** `C:\Program Files\R\R-4.6.1\bin\Rscript.exe` (`DBI`, `RSQLite`, `dplyr`, `survey`, `mgcv`, `car`, `marginaleffects`, `ggplot2`, `patchwork`, `scales`, `performance`).
- **Catatan Arsitektur Windows:** Kebijakan Application Control pada perangkat riset sebelumnya memblokir DLL `lme4`/`glmmTMB`/`WeMix`/`pROC` (R) dan `pyarrow`/statespace (Python), sehingga Fase 3–4 distandardisasi aman ke **AGHQ-15 + PSU Sandwich** (Python) & **`mgcv::gam` REML + `survey::svyglm`** (R) serta Mann-Whitney Rank-Sum AUC murni. Pada perangkat aktif saat ini, R `4.6.1` dapat memuat `lme4` & `glmmTMB` secara lokal (dipakai pada eksperimen `data/examples/quickstart_multilevel.R` per `2026-11-29`), sedangkan `.venv` Python belum terpasang di mesin ini.
