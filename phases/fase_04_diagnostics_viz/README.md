# Fase 4: Diagnostik, Uji Sensitivitas, Tabel APA 7th, & Visualisasi Model (`Python ↔ R Side-by-Side`)

Mengaudit kekokohan model Fase 3 menggunakan metrik diagnostik dan 4 skenario sensitivitas pada `M3_Context_Wave`, lalu menghasilkan tabel publikasi berstandar APA 7th dan grafik vektorial 300 DPI berpalet Okabe-Ito.

## Pemetaan Skrip Python vs R

| Tugas Fase 4 | Skrip Python (`python/`) | Skrip R (`r/`) | Output di `tables/` & `figures/` |
| :--- | :--- | :--- | :--- |
| **Diagnostik (`VIF`, `ROC-AUC`, `Tjur R2`, `Brier`) + 4 Sensitivitas (`S1–S4`)** | [`01_diagnostics_sensitivity.py`](python/01_diagnostics_sensitivity.py) | [`01_diagnostics_sensitivity.R`](r/01_diagnostics_sensitivity.R) | `{py,r}_diagnostics_vif_auc.csv`, `{py,r}_diagnostics_vif_terms.csv`, `{py,r}_sensitivity_summary.csv` |
| **Tabel APA 7th (`Table 2 & 3`) + `Fig 4` (G-Comp Margins) + `Fig 5` (Caterpillar 27 Kab/Kota)** | [`02_apa_tables_figures.py`](python/02_apa_tables_figures.py) | [`02_apa_tables_figures.R`](r/02_apa_tables_figures.R) | `{py,r}_table2_apa_track_a.{csv,md}`, `{py,r}_table3_apa_track_b.{csv,md}`, `{py,r}_fig4_*.png`, `{py,r}_fig5_*.png` |

## 4 Skenario Uji Sensitivitas Wajib (`M3_Context_Wave`)
1. **`S1_Trimmed_P99`**: Bobot individu dipangkas pada persentil ke-99 (`weind_trim_p99`) lalu dinormalisasi ulang per klaster `(tahun, kode_bps)`.
2. **`S2_Typical_Age_11_19`**: Pembatasan populasi siswa usia sekolah menengah lazim (`is_typical_age_11_19 = 1`).
3. **`S3_All_Secondary_Incl_NonFormal`**: Memasukkan jalur kesetaraan (`Paket B/C`) dan pendidikan khusus (`SMPLB/SMLB`) ($N=29{,}802$ Track A; $N=14{,}507$ Track B).
4. **`S4_Add_Internet_At_School`**: Menambahkan kovariat akses internet di sekolah (`R810_D`) untuk memeriksa sensitivitas endogenitas PJJ vs sekolah.

## Cara Menjalankan Side-by-Side

```powershell
# Python
.venv\Scripts\python.exe phases/fase_04_diagnostics_viz/python/01_diagnostics_sensitivity.py
.venv\Scripts\python.exe phases/fase_04_diagnostics_viz/python/02_apa_tables_figures.py

# R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_04_diagnostics_viz/r/01_diagnostics_sensitivity.R
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_04_diagnostics_viz/r/02_apa_tables_figures.R
```
