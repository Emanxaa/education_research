# Project State — `J2-T1` (`education_research`)

**Terakhir Diperbarui:** `2026-12-30`  
**Direktori Revisi Aktif:** `D:\JURNAL\RESED\education_research` (clone `origin/main` `9aa8a89`, belum di-push)  
**Repositori GitHub:** https://github.com/Emanxaa/education_research  
**Target Jurnal:** *Informatics in Education* (*Scopus Q1 Education / Q2 CS, Diamond Open Access Rp 0*)

---

## Status Fase Saat Ini

| Fase | Status | Ringkasan Hasil Terverifikasi (`Python` & `R` Side-by-Side) |
| :--- | :---: | :--- |
| **Fase 1: Data Engineering & QA (`16/16 PASS`)** | Selesai | `verify_master_db.py` `ALL ASSERTIONS PASSED`; crosswalk verbatim BPS `2020–2023` di [`tables/table_crosswalk_susenas_2020_2023.md`](tables/table_crosswalk_susenas_2020_2023.md). |
| **Fase 2: Survey-Weighted EDA (`TSL Strata x PSU`)** | Selesai | Paritas `0.000 pp`; label `r_eda_fig1..3` diperbarui ke *Structured ICT Learning (R812)*. |
| **Fase 3: Pemodelan Multilevel (`M0–M4`)** | Selesai | 15 model `AGHQ-15` (Python) & `mgcv::gam` REML + `survey::svyglm` (R) konvergen `100%` (`max |Δβ| = 0.00000`). |
| **Fase 4: Diagnostik, Margins, Moran's I, `R811_K` & Visual** | Selesai | `Track B G-Computation AME` (`Py↔R max |Δ| = 0.0000 pp`), `Global Moran's I` (Queen 27 kab/kota, `OL` sig., `R812` non-sig.), `mgcv MRF` sensitivity (`|ΔOR| < 0.6%`), `R811_K` (`PC OR = 1.82***`), plus **`fig0_conceptual_framework_toc`** & **`r_fig6_track_b_predicted_margins.png`**. |
| **Fase 5: Revisi V1 (`docs/` HTML + PDF & QA Audit)** | Selesai | [`docs/manuscript_v2.qmd`](docs/manuscript_v2.qmd) + [`docs/references.bib`](docs/references.bib) (`32/32` 1:1, 0 orphan) → ter-render ke [`docs/manuscript_v2.html`](docs/manuscript_v2.html) & [`docs/manuscript_v2.pdf`](docs/manuscript_v2.pdf); [`docs/revision_response_matrix_v1.md`](docs/revision_response_matrix_v1.md) (`35/35` poin). |
