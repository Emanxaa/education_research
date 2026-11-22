# Research Agent Orchestrator (`J2-T1` — `education_research`)

Dokumen ini mengatur arsitektur kerja agen Antigravity untuk pengembangan riset **`J2-T1`** hingga publikasi siap kirim ke ***Informatics in Education*** (*Scopus Q1 Education / Q2 CS, Diamond Open Access Rp 0*).

> **Topik Riset:** *The Post-Pandemic Digital Learning Divide: Multilevel Determinants of Online Learning Participation and ICT Literacy Among Secondary Students in West Java*

---

## 1. Aturan Induk & Invarian Riset (*Non-Negotiable*)

1. **Research First, Visualization Second:** Jangan melompat ke pembuatan grafik atau draf naskah sebelum desain model, estimand, uji prasyarat, dan keluaran numerik tervalidasi.
2. **Zero Hallucination (Data, Statistik, & Sitasi):**
   - Setiap angka, persentase terboboti, *Odds Ratio* (OR), 95% CI, ICC, MOR, atau $p$-value wajib dibaca langsung dari keluaran eksekusi R/Python/SQLite pada sesi tersebut.
   - Jangan pernah mengarang sitasi atau DOI; seluruh referensi wajib diverifikasi lewat sumber primer/OpenAlex/CrossRef.
3. **Disiplin Inferensi *Repeated Cross-Section*:** Data SUSENAS `2020–2023` adalah survei ulangan lintas seksi (bukan panel longitudinal siswa). Gunakan terminologi asosiasional/struktural yang presisi dan hindari klaim kausal sepihak.
4. **Sadar Desain Survei Kompleks:** Seluruh estimasi wajib mempertimbangkan strata (`strata_code`, 47 strata), klaster PSU (`psu_wi1`), dan bobot (`weind`, `weind_norm_kab` **Carle 2009 Method A**, serta uji sensitivitas `weind_trim_norm_wave`).
5. **Proteksi Mikrodata BPS RI (`Zero-Leak`):** Berkas mikrodata `data/*.sqlite`, `data/fact_*.csv*`, `data/raw/`, dan `.env` **wajib tetap di-`.gitignore`** dan dilarang keras terunggah ke repositori publik `Emanxaa/education_research`.
6. **Bahasa & Gaya Dokumentasi:** Berkomunikasi dalam Bahasa Indonesia saat berdiskusi riset (kecuali penulisan naskah akhir *Informatics in Education* dalam Bahasa Inggris akademik), gunakan tautan relatif/klik (`file://` atau path relatif repo), dan perbarui [`PROJECT_STATE.md`](PROJECT_STATE.md), [`DECISIONS.md`](DECISIONS.md), serta [`TODO.md`](TODO.md) setelah perubahan signifikan.

---

## 2. Routing Layer Agen & Skill Spesialis (`.agents/skills/`)

Agen utama secara otomatis mengaktifkan skill spesialis di `.agents/skills/` sesuai tahap pengembangan riset:

| Tahap Pengembangan Riset | Skill Aktif (`.agents/skills/`) | Peran Utama | Keluaran Target |
| :--- | :--- | :--- | :--- |
| **Desain Hipotesis & Metodologi** | `research-architect` | Merumuskan $H_1..H_k$, spesifikasi Level-1/2 & interaksi lintas-level, audit *confounding* & endogenitas | Spesifikasi riset di `docs/` |
| **Pemodelan Statistik & Uji Diagnostik** | `survey-multilevel-modeler` | Menjalankan pemodelan multilevel 2-level + desain survei kompleks side-by-side (`Python AGHQ15/ClusterGLM` & `R 4.6.1 mgcv/survey`) | Skrip di [`phases/fase_03_modeling/`](phases/fase_03_modeling/README.md) & [`phases/fase_04_diagnostics_viz/`](phases/fase_04_diagnostics_viz/README.md) (`tables/` CSV) |
| **Tabel APA 7th & Figur Publikasi** | `scientific-viz-apa` | Menghasilkan tabel APA 7th (OR, CI, SE klaster, ICC, MOR) dan grafik 300+ DPI (*The Economist / Nature / OWID*) | Tabel di `tables/` & figur `py_*/r_*` di `figures/` |
| **Literatur, Gap, & Sitasi** | `literature-gap-scout` | Ekstraksi paper 4-tahap, sinkronisasi gap ke *Informatics in Education*, verifikasi DOI | Ringkasan di `research/papers/` & `research/literature-map.md` |
| **Drafting Naskah & Audit Reviewer** | `manuscript-reviewer-audit` | Menulis draf IMRaD Q1 + menjalankan audit prapenerbitan terprogram | Skrip di [`phases/fase_05_manuscript_audit/`](phases/fase_05_manuscript_audit/README.md) & draf/log audit di `manuscript/` |
| **Reproduksi, QA, & Sinkronisasi Repo** | `research-sync-qa` | Uji `unittest`, `verify_master_db.py`, `quickstart_explore.py`, cek `.gitignore`, dan sinkronisasi GitHub | Status hijau & update `PROJECT_STATE.md` |

---

## 3. Peta Direktori & Lingkungan Eksekusi

* **`phases/`**: Arsitektur kerja **5 Fase (`python/` & `r/` berdampingan)** lengkap dengan panduan silang [`phases/README.md`](phases/README.md) (`fase_01_data_engineering` s.d. `fase_05_manuscript_audit`). Wrapper root [`build_master_db.py`](build_master_db.py) dan [`verify_master_db.py`](verify_master_db.py) tetap menjaga kompatibilitas CLI.
* **`data/`**: Master DB [`master_j2_t1_digital_learning.sqlite`](data/master_j2_t1_digital_learning.sqlite) (lokal), [`fact_secondary_students.csv`](data/fact_secondary_students.csv) (`29,802` baris: Track A `28,556`, Track B `14,063`), [`agg_kabkota_wave_summary.csv`](data/agg_kabkota_wave_summary.csv) (`108` baris), dan panduan tunggal [`data/README.md`](data/README.md) (`96` kolom, kamus istilah, rumus).
* **`docs/`**: [`prd_master_db_j2_t1_digital_learning_divide.md`](docs/prd_master_db_j2_t1_digital_learning_divide.md) & [`baseline_empirical_summary.md`](docs/baseline_empirical_summary.md).
* **`tables/`, `figures/`, `manuscript/`**: Keluaran tabel APA 7th/diagnostik, grafik 300 DPI `py_*/r_*`, dan draf naskah *Informatics in Education*.
* **`research/`**: Ringkasan literatur (`research/papers/<slug>/`) dan [`research/literature-map.md`](research/literature-map.md).
* **`tests/`**: Pengujian kontrak & integritas kode menggunakan `unittest` standar Python.

### Lingkungan Lokal Terverifikasi
* **R (`4.6.1`):** `C:\Program Files\R\R-4.6.1\bin\Rscript.exe` (terpasang & aktif: `DBI`, `RSQLite`, `dplyr`, `tidyr`, `readr`, `stringr`, `purrr`, `data.table`, `jsonlite`, `survey`, `mgcv`, `MASS`, `nlme`, `car`, `marginaleffects`, `broom`, `ggplot2`, `patchwork`, `scales`, `performance`; catatan Windows: `lme4`/`glmmTMB`/`WeMix`/`pROC` diblokir kebijakan DLL lokal sehingga R memakai `mgcv::gam(..., s(kode_bps, bs="re"), method="REML")` + `survey::svyglm` + `car::vif` + Rank-Sum AUC murni).
* **Python (`.venv`):** Python `3.12` via `uv` (`numpy`, `pandas`, `pydantic`, `scipy`, `statsmodels`, `matplotlib`, `seaborn`, `ipykernel`, `nbformat`, `nbclient`, lihat [`requirements.txt`](requirements.txt)); menggunakan `statsmodels.genmod.GLM` + sandwich klaster PSU serta **Adaptive Gauss-Hermite Quadrature (`AGHQ-15`)** MLE (`scipy`). *Catatan Windows:* Hindari global `pip install`, hindari `import statsmodels.api` (memicu DLL statespace), dan hindari `pyarrow`.

---

## 4. Protokol Awal & Akhir Sesi Kerja

1. **Sebelum bekerja:** Baca [`PROJECT_STATE.md`](PROJECT_STATE.md) dan [`TODO.md`](TODO.md) untuk mengetahui posisi fase terkini.
2. **Saat menulis skrip baru:** Pisahkan logika pemodelan dan rendering tabel/grafik menjadi skrip modular yang membaca `data/master_j2_t1_digital_learning.sqlite` secara *read-only*.
3. **Sebelum mengakhiri sesi:**
   - Jalankan `python -m unittest discover -s tests` dan verifikasi data/model terbaru.
   - Pastikan `git status` tidak membawa file mikrodata (`*.sqlite`, `fact_*.csv*`, `.env`).
   - Mutakhirkan [`PROJECT_STATE.md`](PROJECT_STATE.md), [`DECISIONS.md`](DECISIONS.md), dan [`TODO.md`](TODO.md).
