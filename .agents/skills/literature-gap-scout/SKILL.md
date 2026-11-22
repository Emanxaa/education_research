---
name: literature-gap-scout
description: >-
  Manages literature search, 4-stage paper extraction, research gap synthesis aligned with
  Informatics in Education, and DOI citation verification into research/papers/ and
  research/literature-map.md. Use when processing PDF/text papers, mapping state-of-the-art
  digital divide studies, or verifying references for the manuscript.
---

# Literature & Gap Synthesizer Skill

Mengelola fondasi pustaka penelitian `J2-T1` dengan prinsip **Zero Invented Citations**.

## Langkah Kerja

1. **Penelusuran & Verifikasi Sumber:**
   - Prioritaskan jurnal target ***Informatics in Education***, literatur *post-pandemic digital divide*, *smartphone-vs-computer access gap* (*mobile-only underclass* / *device divide*), *ICT literacy*, dan *survey-weighted multilevel modeling* (**Carle 2009**, **Snijders & Bosker**, **Pfeffermann**).
   - Verifikasi setiap DOI, penulis, tahun, volume, dan judul langsung dari PDF lokal, CrossRef/OpenAlex API, atau sumber web tervalidasi — jangan pernah menebak DOI atau halaman dari memori.
2. **Ekstraksi 4-Tahap per Paper (`research/papers/<slug>/summary.md`):**
   - Untuk setiap paper utama yang dianalisis, dokumentasikan: (1) Masalah & konteks geografis/jenjang, (2) Metode statistik & desain survei (apakah memperhitungkan bobot kompleks & multilevel?), (3) Dataset & definisi variabel TIK/daring, (4) Temuan kunci, keterbatasan, dan celah spesifik yang diisi oleh `J2-T1` di Jawa Barat.
3. **Mutakhirkan Peta Literatur (`research/literature-map.md`):**
   - Tambahkan baris ringkas ke matriks perbandingan di `research/literature-map.md` (Penulis/Tahun, Konteks, Desain Data, Metode, Temuan Kunci, Gap relatif `J2-T1`, DOI terverifikasi).

## Verifikasi Wajib
- Pastikan setiap klaim *"prior studies overlooked..."* dalam naskah memiliki minimal 2–3 rujukan terverifikasi di `research/literature-map.md`.
- Pastikan seluruh DOI pada daftar referensi mengikuti format `https://doi.org/...` dan sesuai dengan hasil pengecekan aktual.
