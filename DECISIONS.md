# Decisions Log — `J2-T1`

Catatan keputusan metodologis, arsitektur data, dan tata kelola repositori.

---

## [2026-11-17] ADR-001: Pemisahan Track A (`2020–2023`) dan Track B (`2022–2023`)
- **Konteks:** Variabel `R812` (*ICT literacy / belajar TIK*) dan `R611` (*school_sector*: Negeri vs Swasta) baru diperkenalkan BPS mulai SUSENAS Maret `2022`, sedangkan *online learning* tersedia di seluruh `2020–2023`.
- **Keputusan:** Mempertahankan dua flag inklusi eksplisit di `fact_secondary_students`: `in_track_a_formal = 1` (`2020–2023`, $N = 28,556$) untuk dinamika pandemi-ke-pascapandemi *online learning*, dan `in_track_b_formal = 1` (`2022–2023`, $N = 14,063$) untuk analisis paralel `online_learning` & `ict_literacy` serta efek sektor sekolah.
- **Konsekuensi:** Kedua outcome dimodelkan konsisten tanpa mengorbankan rentang waktu 4 tahun maupun kedalaman variabel pasca-pandemi.

## [2026-11-17] ADR-002: Pemilihan Model 2-Level (`Siswa -> 27 Kab/Kota`) dibanding 3-Level (`RT`)
- **Konteks:** Hasil audit terhadap `fact_secondary_students` menunjukkan **`90.20%`** rumah tangga sampel hanya memiliki `1` siswa menengah (hanya `9.80%` memiliki $\ge 2$ siswa).
- **Keputusan:** Menjadikan **2-level (`Siswa` dalam `27` `kode_bps`) dengan efek gelombang & cluster-robust SE di tingkat `psu_wi1`** sebagai spesifikasi utama daripada memaksakan random intercept RT 3-level yang rawan *singular fit*.
- **Konsekuensi:** Stabilitas konvergensi GLMM terjamin dengan ukuran klaster Kab/Kota `min = 585`, `median = 995`, `max = 1,512`.

## [2026-11-17] ADR-003: Pembobotan Survei Kompleks (`weind_norm_kab` + Sensitivitas P99)
- **Konteks:** Rasio $\max/\min(\text{weind})$ mencapai `1,006.9–2,693.5` dan $\text{DEFF}_{\text{Kish}} = 1.660$ ($N_{\text{eff}} = 17,199.2$).
- **Keputusan:** Menyediakan `weind_norm_kab` (**Carle 2009 Method A**), `weind_norm_wave`, `weind` asli (untuk `survey::svyglm`), dan `weind_trim_norm_wave` (*winsorized P99*) untuk perbandingan sensitivitas wajib.

## [2026-11-17] ADR-004: Crosswalk Kuesioner Kritis (`R811_B` vs `R811_H`, KIP/PIP `2022`, `STRATA` `2023`)
- **Keputusan:** Mengunci `YEAR_SCHEMA_MAP` di `build_master_db.py`:
  1. `online_learning`: `R811_B == 'B'` (`2020–2021`) $\rightarrow$ `R811_H == 'H'` (`2022–2023`).
  2. `2022`: `R615` adalah subsidi kuota internet, sehingga `KIP = R616`, `PIP = R617` (`2023`: `KIP = R615`, `PIP = R616`).
  3. `STRATA` `2023` direkonstruksi eksak `1:1` dari `int(R102) * 10 + int(R105)` (`47` strata).

## [2026-11-17] ADR-005: Proteksi Mikrodata pada Repositori Publik `Emanxaa/education_research`
- **Keputusan:** Mikrodata tingkat siswa/RT (`data/*.sqlite`, `data/fact_*.csv*`) serta `.env` diabaikan via `.gitignore` dan hanya disimpan lokal, sedangkan kode ETL, `config/master_wilayah.json`, `CODEBOOK.csv`, `agg_kabkota_wave_summary.csv`, `qa_audit_report.md`, dan panduan tunggal `data/README.md` dipublikasikan ke GitHub.

## [2026-11-21] ADR-006: Migrasi Fokus Pengembangan ke `D:\IPB\ARTS\research_1`
- **Keputusan:** Mengalihkan ruang kerja aktif pengembangan riset `J2-T1` ke `D:\IPB\ARTS\research_1` (terhubung ke remote `origin Emanxaa/education_research`, dengan salinan cadangan awal tetap dipertahankan aman di `d:\IPB\aiels\experiments\j2_t1_digital_learning_divide`), lengkap dengan arsitektur agen Antigravity (`AGENTS.md` + `6` skill `.agents/skills/`).

## [2026-11-21] ADR-007: Penguatan QA Gate Fase 1 (`16/16 PASS`) & Auto-Sync Metadata
- **Keputusan:** Menambahkan pemeriksaan eksplisit konservasi populasi (`KOR IND FWT == KP WEIND`), *lossless* 1:1 *household join*, bijeksi `STRATA`/`PSU`, stabilitas `weind_norm_kab`/`weind_trim_norm_wave`, pemeriksaan KIP/PIP di ke-4 tahun, serta regenerasi otomatis `checksums_sha256.txt` dan `manifest.json` di akhir `build_master_db.py` (menghapus dead code `prev_attending_col` dan `write_data_dictionary`).

## [2026-11-21] ADR-008: Desain Survei Kompleks pada EDA Python (`phases/fase_02_eda/python/survey_utils.py`)
- **Keputusan:** Menggunakan estimator *Taylor-linearized ultimate-cluster variance* (`strata_code`, `psu_wi1`, `weind`, `lonely.psu="adjust"`) yang terverifikasi identik 5 desimal terhadap `R survey::svydesign` untuk seluruh 95% CI dan uji Wald pada notebook EDA Python (`phases/fase_02_eda/python/01_eda_survey_weighted.ipynb`).

## [2026-11-22] ADR-009: Arsitektur 5 Fase Side-by-Side (`Python ↔ R`) & Kompatibilitas Wrapper Root
- **Keputusan:** Menata ulang seluruh alur kerja penelitian ke `phases/fase_01..fase_05` dengan subdirektori terpisah `python/` dan `r/` berdampingan pada tiap fase plus `phases/README.md`, sembari mempertahankan wrapper tipis [`build_master_db.py`](build_master_db.py) & [`verify_master_db.py`](verify_master_db.py) di root agar perintah CLI publik GitHub tetap kompatibel.

## [2026-11-22] ADR-010: Standardisasi Engine Multilevel Tahan-Kebijakan-DLL Windows (`AGHQ-15` & `mgcv::gam`)
- **Konteks:** Kebijakan *Application Control* Windows memblokir DLL `lme4`/`glmmTMB`/`WeMix`/`pROC` di R dan modul Cython statespace `statsmodels.api` / `pyarrow` di Python, sementara kuadratur Gauss-Hermite non-adaptif 21 titik mengalami *grid-aliasing* pada klaster besar ketika $\tau \approx 0.37$ (`Track B ict_literacy`, menggeser SE Level-2 `KOTA` dari `0.163` ke `0.077`).
- **Keputusan:**
  1. Python GLMM mengadopsi **15-point Adaptive Gauss-Hermite Quadrature (`AGHQ-15`, Pinheiro & Bates 1995)** dengan gradien analitik + bobot Carle (`weind_norm_kab`), yang pulih penuh ke `SE(KOTA) = 0.157` dan cocok dengan R hingga `ΔPCV` finite-cluster ML vs REML.
  2. R memakai **`mgcv::gam(..., s(kode_bps, bs="re"), method="REML")`** dengan fallback otomatis ke `lme4::glmer` jika tersedia, dipasangkan dengan **`survey::svyglm`** (paritas `max |Δβ| = 0.00000` terhadap `ClusterGLM_WEIND` Python) serta Mann-Whitney Rank-Sum ROC-AUC tanpa ketergantungan `pROC.dll`.

## [2026-11-29] ADR-011: Sinkronisasi `data_penelitian_1` ↔ `education_research/data/`
- **Konteks:** Pada perangkat aktif, skrip `../data_penelitian_1/examples/quickstart_multilevel.R` diperbarui dengan eksperimen `glmmTMB` Tahap 1–6 (yang dapat dimuat di R `4.6.1` lokal), sementara salinan `master_j2_t1_digital_learning.sqlite` & `fact_household_context.csv.gz` lokal berasal dari rilis `2026-11-17` (`qa_audit_log = 13`), bukan hash `2026-11-21` pada metadata git `1853ab7`.
- **Keputusan:** Menyalin `examples/quickstart_multilevel.R` terbaru ke `data/examples/quickstart_multilevel.R`, menyamakan `qa_audit_report.md`, serta meregenerasi `checksums_sha256.txt` dan `manifest.json` di kedua direktori agar seluruh 11 berkas identik dan 9/9 SHA-256 terverifikasi `MATCH`.
- **Konsekuensi:** `quickstart_explore.py` / verifikasi SHA-256 konsisten pada kedua direktori; baris `install.packages(...)` pada `quickstart_multilevel.R` di-comment agar skrip aman dijalankan via `Rscript`.

## [2026-12-30] ADR-011: Kunci Konstruk `R812` & Dokumentasi Structural Wording Shift `R811`
- **Konteks:** Review substantif `REVISI_V0.txt` menyoroti bahwa `R812` mengukur partisipasi belajar TIK, bukan kompetensi objektif (*ICT literacy*), serta adanya risiko klaim *durability* dan *spatial heterogeneity*.
- **Keputusan:** Berdasarkan inspeksi verbatim PDF resmi BPS `VSEN20.K–VSEN23.K`, `R812` dikunci sebagai **`structured ICT learning participation`** (formal/nonformal ber-kurikulum, non-otodidak; redaksi 2023 *diperluas* namun tetap turun `-9.15 pp`). Pergeseran `R811_B → R811_H` (`2021→2022`) didokumentasikan eksplisit di `tables/table_crosswalk_susenas_2020_2023.{csv,md}` dan `@tbl-crosswalk`.

## [2026-12-30] ADR-012: Uji Spasial Global Moran's I Aljabar Matriks Murni & Sensitivitas `mgcv MRF`
- **Konteks:** Kebijakan DLL Windows memblokir `spdep`/`sf` (`ADR-010`).
- **Keputusan:** Mengimplementasikan Global Moran's I (matriks ketetanggaan Queen 27 Kab/Kota `config/jabar_queen_adjacency.json`, 9,999 permutasi, `seed=42`) dengan aljabar matriks murni di Python & R (`03_track_b_margins_moran.{py,R}`). Hasil: `Online learning` menunjukkan klasterisasi spasial signifikan (`Track A I=0.277, p=0.022`; `Track B I=0.462, p<0.001`), sedangkan **`R812` tidak signifikan (`I=0.095, p=0.320`)**. Cek sensitivitas `mgcv::gam(..., bs='mrf')` (`05_spatial_mrf_sensitivity.R`) mengonfirmasi stabilitas penuh seluruh OR inti (`|ΔOR| < 0.6%`).

## [2026-12-30] ADR-013: Track B G-Computation Margins & Uji Mekanisme `R811_K`
- **Keputusan:** Menambahkan probabilitas terprediksi & AME (delta-method 95% CI) untuk Track B (`Py↔R max |Δ| = 0.0000 pp`) serta uji pelengkap `R811_K` (*digital content creation*, `N=14,063`): `2023` `7.63%` PC vs `3.08%` HP (`OR = 1.82 [1.36, 2.43]***`), memperkuat penjelasan teoretis *material access*.

## [2026-12-30] ADR-014: Single-Source Quarto Publication di `docs/` (HTML + Typst PDF)
- **Keputusan:** Menggunakan `docs/manuscript_v2.qmd` + `docs/references.bib` (32 referensi terverifikasi, 0 orphan) + `docs/_quarto.yml` untuk merender ganda ke `docs/manuscript_v2.html` (`embed-resources: true`) dan `docs/manuscript_v2.pdf` (Typst).
