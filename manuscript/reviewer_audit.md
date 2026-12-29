# Pre-Flight Reviewer & Editorial Audit — `J2-T1` (*Informatics in Education*)

- **Target Manuscript:** [draft_j2_t1.md](draft_j2_t1.md)
- **Audit Date:** `2026-12-28`

---

## 1. Pemeriksaan 6 Poin Wajib

1. **Zero Data Hallucination (`PASS`):**
   - Seluruh angka deskriptif (Table 1 & kuadran Track B), uji Wald (`+28.23 pp`, `+33.43 pp`), Odds Ratio (`4.88`, `3.14`, `1.38`, `1.04`, `0.17`), komponen varians (`ICC`, `MOR`, `PCV`), margin G-computation (`68.68%`–`33.33%`), residu Kab/Kota (`KOTA SUKABUMI 2.26`, `KABUPATEN SUMEDANG 0.50`), serta ukuran sampel (`28,556`, `14,063`, `102,538`) cocok persis dengan berkas CSV di `tables/` dan `data/qa_audit_report.md`.
2. **Konsistensi Hipotesis / Pertanyaan Riset (`PASS`):**
   - Keempat pertanyaan riset (`RQ1` trajektori, `RQ2` perangkat vs konektivitas, `RQ3` SES/sekolah, `RQ4` heterogenitas 27 Kab/Kota) dijawab tuntas oleh Tabel 1–3, Figur 1–5, dan bagian Diskusi.
3. **Validitas Statistik (`PASS`):**
   - Desain 2-level (`90.20%` RT tunggal) dijelaskan transparan; konvergensi seluruh 15 model R (`mgcv::gam REML`) & Python (`AGHQ-15`) terverifikasi; paritas `SurveyGLM` `max |Δβ| = 0.000000`; `max_vif = 2.634 < 5.0`; dan 4 uji sensitivitas (`S1–S4`) dilaporkan lengkap.
4. **Disiplin Non-Kausal (`PASS`):**
   - Naskah menjaga terminologi asosiasional/struktural (*"predicts"*, *"is associated with"*, *"exhibited"*) dan menyatakan secara eksplisit keterbatasan desain observasional *repeated cross-section* serta potensi seleksi `internet_at_school` (`R810_D`).
5. **Visual-Story Alignment (`PASS`):**
   - Kelima figur (`r_eda_fig1..3`, `r_fig4`, `r_fig5`) terpasang sejalan dengan alur argumen dari trajektori pandemi → divergensi perangkat → disparitas spasial.
6. **Kualitas Referensi (`PASS`):**
   - Seluruh 26 sitasi dalam teks hadir di daftar pustaka, dan daftar referensi memuat **28 DOI terverifikasi (`https://doi.org/10.*`)** tanpa rujukan kosong.

---

## 2. Skoring Reviewer (`/10` per Dimensi)

| Dimensi Evaluasi | Skor | Catatan Reviewer & Kekuatan/Peluang |
| :--- | :---: | :--- |
| **Kebaruan (*Novelty*)** | **9.0 / 10** | Mengisi celah penting: membandingkan `online_learning` dan `ict_literacy` paralel selama 4 gelombang (`2020–2023`) di Jawa Barat serta membuktikan divergensi mekanisme internet rumah vs PC/laptop. |
| **Validitas Statistik** | **9.2 / 10** | Desain survei kompleks (`Strata × PSU`), penskalaan Carle (2009), validasi silang `Python AGHQ-15 ↔ R mgcv::gam REML ↔ survey::svyglm`, G-computation margins, dan 4 uji sensitivitas sangat solid. *(Catatan opsional sebelum finalisasi: lengkapi nomor volume/halaman untuk 4 referensi tahun 2013–2021 bila ingin diseragamkan penuh ke format APA cetak.)* |
| **Visualisasi** | **9.0 / 10** | Lima figur 300 DPI berpalet Okabe-Ito informatif dan mendukung narasi secara langsung. |
| ***Storytelling* Akademik** | **9.2 / 10** | Alur *Results-first* jernih; bagian Discussion mengupas hilangnya akses lab komputer saat 2021, *digital detachment* (`39.42%`), *household resource dilution* (`hh_size_c`), *compositional sorting* sekolah swasta, serta kontras 23/27 daerah yang menurun vs 4 daerah yang naik di Jawa Barat. |
| **Kelayakan *Informatics in Education*** | **9.0 / 10** | Terhubung erat dengan artikel *Informatics in Education* (`Gümüş et al., 2024`; `Charytanowicz, 2023`; `Bagdonaitė & Dagienė, 2025`), *Structured Abstract* dan *Contribution and implications* sesuai pedoman jurnal. |

**Kesimpulan Audit:** Seluruh dimensi bernilai **$\ge 8.8 / 10$** dan siap menjalani pemeriksaan skrip otomatis `--strict`.
