# Ekstraksi 4-Tahap — Rabe-Hesketh & Skrondal (2006)

- **Sitasi:** Rabe-Hesketh, S., & Skrondal, A. (2006). Multilevel modelling of complex survey data. *Journal of the Royal Statistical Society: Series A (Statistics in Society)*, 169(4), 805–827.
- **DOI Terverifikasi:** https://doi.org/10.1111/j.1467-985X.2006.00426.x

## 1. Masalah & Konteks
Mengembangkan kerangka estimasi *pseudo-maximum likelihood* untuk model logistik/generalized multilevel pada data survei bertingkat kompleks dengan bobot seleksi di berbagai level.

## 2. Metode Statistik & Desain Survei
Merumuskan *pseudolikelihood* terbobot yang diintegrasikan secara numerik menggunakan **Adaptive Gauss-Hermite Quadrature (`AGHQ`)** serta *sandwich standard errors* yang memperhitungkan klasterisasi desain survei.

## 3. Dataset & Definisi Variabel
Formulasi analitik dan ilustrasi empiris data survei bertingkat dengan bobot probabilitas tidak seragam.

## 4. Temuan Kunci, Keterbatasan, & Celah untuk `J2-T1`
- **Temuan:** Kuadratur adaptif (`AGHQ`) krusial untuk mencegah bias aproksimasi integral pada klaster berukuran besar dan nilai $\tau$ moderat hingga tinggi.
- **Relevansi `J2-T1`:** Menjadi rujukan langsung desain komplementer Fase 3 (`ADR-010`): `AGHQ-15` (Python) dan `mgcv::gam REML` (R) untuk estimasi klaster 27 Kab/Kota, berdampingan dengan *population-average* `survey::svyglm` berstrata `strata_code × psu_wi1`.
