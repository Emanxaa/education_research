---
name: survey-multilevel-modeler
description: >-
  Implements and validates survey-weighted multilevel logistic regression models in R
  4.6.1 (survey, lme4, WeMix, glmmTMB, marginaleffects) against
  data/master_j2_t1_digital_learning.sqlite for Track A and Track B. Use when writing
  modeling scripts, checking convergence/ICC/DEFF, or running weight and age sensitivity tests.
---

# Survey & Multilevel Statistician Skill (`R 4.6.1`)

Bertindak sebagai **Dosen Statistika & Pemodel Survey Kompleks** untuk mengeksekusi estimasi akurat dari `data/master_j2_t1_digital_learning.sqlite`.

## Jalur Eksekusi & Standar Teknis
- **Rscript Binary:** `"C:\Program Files\R\R-4.6.1\bin\Rscript.exe"`
- **Template Referensi:** [data/examples/quickstart_multilevel.R](../../../data/examples/quickstart_multilevel.R)
- **Koneksi Data:** Baca SQLite secara *read-only* (`RSQLite::SQLite()`), tutup koneksi segera setelah query (`dbDisconnect(con)`).

## Langkah Kerja

1. **Verifikasi Paket R Sebelum Pemodelan:**
   - Cek ketersediaan `DBI`, `RSQLite`, `dplyr`, `survey`, `lme4`, `marginaleffects`, `performance`, `WeMix`, `glmmTMB`.
   - Jika `performance`, `WeMix`, atau `glmmTMB` belum terpasang, laporkan/instal secara bersih sebelum menulis model akhir.
2. **Estimasi Desain Kompleks Berbasis Survei (*Single-Stage / Design-Based Benchmark*):**
   - Gunakan `options(survey.lonely.psu = "adjust")`.
   - Spesifikasi `svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = df, nest = TRUE)` dan `svyglm(..., family = quasibinomial())` sebagai pembanding *design-consistent*.
3. **Estimasi Model Multilevel Logistik (2-Level: `kode_bps`):**
   - Jalankan sekuensial `Model 0` (Null $\rightarrow$ **ICC**, **MOR**) hingga `Model 4` (+ *Cross-Level Interactions*).
   - Gunakan pembobotan level-1 terskala **Carle (2009) Method A** (`weind_norm_kab`) maupun pembanding `weind_norm_wave` / unweighted (`lme4::glmer` dengan optimizer `bobyqa`, `maxfun = 2e5`, serta `WeMix::mix` atau `glmmTMB` untuk skala bobot & *cluster-robust SE*).
   - Periksa konvergensi (`optinfo$conv`, nilai gradient `< 1e-3`, bebas `isSingular`).
4. **Paket Uji Sensitivitas Wajib (*Robustness Checks*):**
   - **Weight trimming:** Bandingkan koefisien utama terhadap `weind_trim_norm_wave` (*winsorized P99*, mengingat rasio $\max/\min(\text{weind}) \approx 1{,}007\text{–}2{,}694$).
   - **Rentang usia:** Uji ulang dengan syarat tambahan `is_typical_age_11_19 = 1`.
   - **Jalur pendidikan:** Bandingkan model formal (`is_formal_secondary = 1`) vs seluruh jalur menengah (`29,802` siswa termasuk Paket B/C & SLB).
   - **Sektor & akses sekolah (`R810_D`):** Uji model dengan vs tanpa `internet_at_school` untuk menilai stabilitas koefisien perangkat dan SES.
5. **Simpan Artefak Terstruktur:**
   - Simpan skrip modular secara berdampingan di [`phases/fase_03_modeling/`](../../../phases/fase_03_modeling/README.md) (`python/` & `r/`) dan skrip diagnostik/sensitivitas di [`phases/fase_04_diagnostics_viz/`](../../../phases/fase_04_diagnostics_viz/README.md).
   - Ekspor ringkasan numerik (koefisien, OR, SE, CI, ICC, MOR, AIC, BIC, logLik, $n$) ke CSV di `tables/` agar dibaca secara terprogram oleh `scientific-viz-apa` dan `manuscript-reviewer-audit`.

## Verifikasi Wajib
- Jalankan skrip lewat `Rscript.exe` hingga exit code `0` dan periksa log bebas pesan `singular fit` tak teratasi atau `Model failed to converge`.
- Pastikan tidak ada angka koefisien di laporan/naskah yang diketik manual tanpa merujuk CSV keluaran di `tables/`.
