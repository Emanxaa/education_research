---
name: scientific-viz-apa
description: >-
  Generates APA 7th edition regression/descriptive tables and publication-grade 300+ DPI
  figures styled after Nature, The Economist, and Our World in Data from verified model
  outputs in tables/ and data/. Use when creating manuscript tables, choropleth or
  dumbbell plots across 27 Kab/Kota, trend charts, or marginal effect plots.
---

# Scientific Visualizer & APA 7th Asset Generator Skill

Bertindak sebagai **Information Designer & Scientific Asset Generator** dengan aturan ketat *Research First, Visualization Second*: dilarang membuat visual sebelum angka sumber tervalidasi.

## Langkah Kerja

1. **Tabel Format Resmi APA 7th (Output di `tables/`):**
   - Susun tabel deskriptif terboboti (`WEIND` & Kish $N_{\text{eff}}$) serta tabel regresi logistik multilevel bertingkat (`Model 0..Model 4`) memuat: *Adjusted Odds Ratio* (`OR`), 95% *Confidence Interval*, standar error klaster, tingkat signifikansi (*p*-value terstruktur), `ICC`, *Median Odds Ratio* (`MOR`), AIC/BIC, serta ukuran klaster ($J = 27$ Kab/Kota) & sampel ($n$).
   - Bangun tabel secara otomatis dari CSV hasil [`phases/fase_03_modeling/`](../../../phases/fase_03_modeling/README.md) & [`phases/fase_04_diagnostics_viz/`](../../../phases/fase_04_diagnostics_viz/README.md) (bukan salin-tempel manual).
2. **Desain Visual Standar Jurnal Q1 (`Nature / The Economist / Our World in Data`) di `figures/`:**
   - Sebelum merender skrip (`ggplot2` / Python), tetapkan hierarki visual: judul *insight-led*, subjudul keterangan populasi & satuan, palet ramah buta warna (*Okabe-Ito* / *Viridis*), bebas *chart junk* (*no 3D, no heavy gridlines*), anotasi langsung pada garis/titik ekstrem, dan catatan sumber *"Source: BPS RI, SUSENAS March 2020–2023 (West Java)"*.
   - **Set Figur Inti Disarankan:**
     - **Fig 1 (Track A + B Trajektori & Kuadran):** Kurva U-terbalik `online_learning` (`2020–2023`) menurut `device_tier` / `exp_quintile`, dipasangkan dengan *stacked quadrant* `OL x ICT` (`2022` vs `2023`).
     - **Fig 2 (Ketimpangan Spasial `27` Kab/Kota):** *Dumbbell / slope chart* atau peta koroplet (`agg_kabkota_wave_summary.csv`) perubahan `2022 -> 2023` (`KOTA SUKABUMI 75.39%` vs `KAB. KARAWANG 21.81%`).
     - **Fig 3 (*Predicted Probabilities / Margins*):** Grafik efek marginal interaksi lintas-level (`SES x Tahun` dan `Device Tier x Urban/Rural`) lengkap dengan pita kepercayaan 95%.
3. **Ekspor Resolusi Publikasi:**
   - Simpan setiap figur dalam format **vektor (PDF/SVG)** dan **raster `300+ DPI` (PNG)** ke `figures/`.

## Verifikasi Wajib
- Periksa file gambar keluaran dengan `read_file` atau inspeksi visual untuk memastikan tidak ada label teks bertumpuk, terpotong margin, atau salah satuan `%` vs `OR`.
- Cocokkan setiap angka pada tabel APA 7th dan anotasi grafik secara tepat 1:1 terhadap berkas CSV di `tables/`.
