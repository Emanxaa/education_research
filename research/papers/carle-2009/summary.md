# Ekstraksi 4-Tahap — Carle (2009)

- **Sitasi:** Carle, A. C. (2009). Fitting multilevel models in complex survey data with design weights: Recommendations. *BMC Medical Research Methodology*, 9, 49.
- **DOI Terverifikasi:** https://doi.org/10.1186/1471-2288-9-49

## 1. Masalah & Konteks
Memecahkan masalah bias estimasi varians komponen level-2 ($\tau^2$) dan koefisien regresi ketika mengestimasi model *generalized linear mixed models* (GLMM) pada data survei kompleks berdesain probabilitas tidak seragam.

## 2. Metode Statistik & Desain Survei
Membandingkan pendekatan penskalaan bobot survei level-1 (termasuk *Method A*: normalisasi bobot agar rata-rata/jumlah bobot dalam tiap klaster sama dengan ukuran sampel klaster $n_j$, serta *Method B*) melalui simulasi Monte Carlo lintas paket statistik (Mplus, MLwiN, GLLAMM).

## 3. Dataset & Definisi Variabel
Data simulasi survei kompleks bertingkat dua dengan variasi ukuran klaster, probabilitas seleksi tak-setara, dan outcome biner/kontinu.

## 4. Temuan Kunci, Keterbatasan, & Celah untuk `J2-T1`
- **Temuan:** Penggunaan bobot survei mentah tanpa penskalaan menghasilkan bias pada estimasi varians acak level-2, sedangkan **Method A** menghasilkan estimasi parameter dan varians klaster yang lebih stabil dan tak-bias.
- **Relevansi `J2-T1`:** Menjadi dasar langsung konstruksi kolom `weind_norm_kab` pada [01_build_master_db.R](../../../phases/fase_01_data_engineering/r/01_build_master_db.R) dan [01_build_master_db.py](../../../phases/fase_01_data_engineering/python/01_build_master_db.py) (`ADR-003`), serta dibandingkan dengan uji sensitivitas bobot *trimmed P99* (`S1`).
