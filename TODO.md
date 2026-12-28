# Backlog & TODO — `J2-T1` (*Informatics in Education*)

## Selesai (Fase 1 – Fase 5 Infrastruktur Side-by-Side `Python ↔ R`)
- [x] Audit *crosswalk* SUSENAS Maret `2020–2023` & validasi PRD Master DB (`docs/prd_master_db_j2_t1_digital_learning_divide.md`)
- [x] **Fase 1 (`phases/fase_01_data_engineering/`):** Implementasi berdampingan `Python` + `R` (`16/16 QA PASS`, lossless join RT, paritas `0.0 pp`) & wrapper root [`build_master_db.py`](build_master_db.py) / [`verify_master_db.py`](verify_master_db.py)
- [x] Setup `.venv` via `uv` (`numpy`, `pandas`, `pydantic`, `scipy`, `statsmodels`, `matplotlib`, `seaborn`) + audit paket `R 4.6.1`
- [x] **Fase 2 (`phases/fase_02_eda/`):** Notebook EDA Python + skrip paralel [`01_eda_survey_weighted.R`](phases/fase_02_eda/r/01_eda_survey_weighted.R) dengan paritas Tabel 1 & Uji Wald `0.000 pp`
- [x] **Fase 3 (`phases/fase_03_modeling/`):** Estimasi bertahap `M0–M4` Track A & Track B menggunakan **AGHQ-15 + PSU Sandwich** (Python) & **`mgcv::gam` REML + `survey::svyglm`** (R) — konvergensi `100%` & `max |Δβ| SurveyGLM = 0.00000`
- [x] **Fase 4 (`phases/fase_04_diagnostics_viz/`):** Diagnostik `VIF < 5` (`2.634`), `ROC-AUC`, `4` uji sensitivitas `S1–S4`, Tabel 2 & Tabel 3 APA 7th, `fig4` G-computation margins, & `fig5` caterpillar 27 Kab/Kota (`300 DPI`)
- [x] **Fase 5 (`phases/fase_05_manuscript_audit/`):** Pipeline QA prapenerbitan *Informatics in Education* (`QA1–QA4 PASS`) siap memeriksa draf di `manuscript/`

## Prioritas Berikutnya (Penulisan Ilmiah & Finalisasi Naskah)
- [x] Lakukan *intake* & verifikasi DOI 20–30 literatur inti ke [`research/literature-map.md`](research/literature-map.md) (`28` literatur `L01–L28` terverifikasi DOI + `8` ringkasan 4-tahap di `research/papers/`)
- [x] Tulis draf naskah IMRaD *Results-first* ([`manuscript/draft_j2_t1.md`](manuscript/draft_j2_t1.md)) lengkap dengan Structured Abstract (`237` kata) & *Contribution and implications* (`120` kata) serta audit reviewer ([`manuscript/reviewer_audit.md`](manuscript/reviewer_audit.md))
- [x] Jalankan [`01_manuscript_qa_audit.R --strict`](phases/fase_05_manuscript_audit/r/01_manuscript_qa_audit.R) (`QA1–QA5 PASS`) & verifikasi aturan `QA5–QA10` (`DOIs=28`, `Placeholders=0`, `CausalHits=0`) *(jalankan ulang `01_manuscript_qa_audit.py --strict` saat `.venv` Python aktif)*
- [ ] Review final (layout template *Informatics in Education*) & commit/push pembaruan ke `Emanxaa/education_research`
