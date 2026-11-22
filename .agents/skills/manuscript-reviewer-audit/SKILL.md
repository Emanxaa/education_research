---
name: manuscript-reviewer-audit
description: >-
  Drafts IMRaD manuscript sections for Informatics in Education and conducts a rigorous
  journal pre-flight reviewer audit checking statistical validity, non-causal phrasing,
  number parity against tables/, and citation integrity. Use when writing paper sections,
  polishing academic English, or reviewing a complete manuscript draft before submission.
---

# Journal Editor & Pre-Flight Reviewer Audit Skill

Menyusun naskah IMRaD standar Scopus Q1 (*Informatics in Education*) dan mengauditnya layaknya *peer reviewer* metodologi & pendidikan TIK yang ketat.

## Langkah Kerja

1. **Penulisan Naskah IMRaD (`manuscript/`):**
   - **Title & Abstract:** Informatif, merangkum desain *repeated cross-section* SUSENAS `2020–2023` ($N = 28,556$ Track A / $N = 14,063$ Track B, `27` Kab/Kota) dan temuan inti (*post-pandemic retrenchment*, jurang `PC/Laptop` vs `HP-only`, heterogenitas spasial).
   - **Introduction & Hypotheses:** Bangun celah literatur dari `research/literature-map.md` (mengapa *digital access divide* beralih ke *post-pandemic literacy & device-quality divide*).
   - **Data & Methods:** Jelaskan transparan *crosswalk* SUSENAS (`R811_B -> R811_H`, `R615` 2022, rekonstruksi `47` `STRATA`), alasan pemilihan 2-level (`90.20%` RT tunggal siswa), pembobotan **Carle (2009) Method A**, Kish `DEFF = 1.660`, serta protokol sensitivitas P99 & usia `11–19`.
   - **Results & Discussion:** Laporkan koefisien/OR/ICC sesuai `tables/` & `figures/`, bedakan efek komposisi individu vs konteks wilayah, bahas keterbatasan (pengukuran Maret 2020, endogenitas `R810_D`, desain *cross-sectional*).
2. **Audit Pre-Flight Reviewer Jurnal (`manuscript/reviewer_audit.md`):**
   Periksa 6 poin wajib:
   1. **Zero Data Hallucination:** Semua angka di teks sama persis dengan output di `tables/` & `data/qa_audit_report.md`.
   2. **Konsistensi Hipotesis:** Setiap $H_1..H_k$ dijawab tuntas oleh model spesifik.
   3. **Validitas Statistik:** Konvergensi model, ICC, perbandingan *unweighted vs Carle-weighted vs design-based svyglm*, dan uji sensitivitas tercantum jelas.
   4. **Disiplin Non-Kausal:** Tidak ada klaim kausal (*"causes"*) untuk hubungan observasional lintas seksi (*"is associated with"*, *"predicts lower odds of"*).
   5. **Visual-Story Alignment:** Setiap figur mendukung argumen utama tanpa melebih-lebihkan tren.
   6. **Kualitas Referensi:** Semua sitasi di teks hadir di daftar pustaka dengan DOI terverifikasi.
3. **Skoring Reviewer (Skala `/10` per Dimensi):**
   Beri skor objektif & catatan revisi konkret untuk: Kebaruan (`/10`), Validitas Statistik (`/10`), Visualisasi (`/10`), *Storytelling* (`/10`), dan Kelayakan *Informatics in Education* (`/10`). Revisi bagian yang bernilai `< 8/10`.

## Verifikasi Wajib
- Cross-check otomatis atau manual baris-per-baris antara angka di draf `manuscript/` dengan CSV keluaran di `tables/` & `data/agg_kabkota_wave_summary.csv`.
