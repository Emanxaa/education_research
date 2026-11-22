---
name: research-architect
description: >-
  Formulates multilevel hypotheses, variable specifications, causal/associational
  identifiability checks, and staged research roadmaps for J2-T1 before statistical
  modeling or plotting begins. Use when planning research questions, defining model
  blocks (Model 0 to Model 4), or auditing potential confounding and endogeneity.
---

# Research Architect Skill (`J2-T1`)

Bertindak sebagai **Research Architect** dengan prinsip *Research First, Visualization Second*. Jangan menulis kode grafik atau klaim hasil sebelum desain model terverifikasi.

## Langkah Kerja

1. **Periksa Fondasi Data:** Tinjau [data/README.md](../../../data/README.md) dan [docs/baseline_empirical_summary.md](../../../docs/baseline_empirical_summary.md) agar seluruh variabel mengacu pada definisi operasional resmi SUSENAS `2020–2023`.
2. **Definisikan Struktur Dual-Track:**
   - **Track A (`in_track_a_formal = 1`, `2020–2023`, $N = 28,556$):** Outcome utama `online_learning` (`Y1`), fokus pada trajektori U-terbalik pandemi (`tahun`) serta kesenjangan perangkat (`device_tier`), sosial-ekonomi (`exp_quintile`, `krt_edu_cat`), dan wilayah (`r105_urban`, `kode_bps`).
   - **Track B (`in_track_b_formal = 1`, `2022–2023`, $N = 14,063$):** Outcome paralel `ict_literacy` (`Y2`, `R812`) & `online_learning` (`Y1`), termasuk sektor sekolah `school_sector` (`Negeri` vs `Swasta`).
3. **Tetapkan Spesifikasi Model Bertingkat (2-Level: Siswa Level-1 dalam 27 Kab/Kota Level-2):**
   - `Model 0 (Null)`: Random intercept `kode_bps` untuk menghitung baseline ICC & MOR.
   - `Model 1 (+ Demografi & Sekolah)`: `age`, `female`, `school_tier`, (+ `school_sector` pada Track B), `has_kip`, `has_pip`.
   - `Model 2 (+ Akses TIK & Ekonomi RT)`: `device_tier`, `internet_at_home`, `exp_quintile` / `log_kapita`, `krt_edu_cat`, `krt_female`, `hh_size`.
   - `Model 3 (+ Gelombang & Wilayah Level-2)`: `tahun`, `r105_urban`, `tipe_wilayah` (`KOTA` vs `KABUPATEN`), serta indikator kontekstual Level-2 (*cluster-mean* atau data eksternal terverifikasi).
   - `Model 4 (+ Cross-Level Interaction)`: Uji moderasi terarah seperti `exp_quintile x tahun`, `exp_quintile x r105_urban`, dan `device_tier x tahun`.
4. **Audit Risiko Metodologis Sebelum Eksekusi:**
   - **Endogenitas `internet_at_school` (`R810_D`):** Tangani hati-hati (evaluasi terpisah / agregat Level-2 agar tidak mencampur penggunaan pribadi dengan suplai sekolah).
   - **Pengukuran Maret `2020`:** Catat sebagai *early-onset baseline* sesaat sebelum penutupan sekolah penuh pertengahan 2020.
   - **Pilihan 2-Level vs 3-Level:** Dokumentasikan bahwa `90.20%` RT hanya memiliki 1 siswa menengah (hanya `9.80%` memiliki $\ge 2$ siswa), sehingga random intercept RT rawan *singular fit*.
5. **Simpan Spesifikasi:** Catat rancangan final dan keputusan metodologi ke `docs/` dan `DECISIONS.md` sebelum diserahkan ke skill `survey-multilevel-modeler`.

## Verifikasi Keluaran
- Setiap hipotesis ($H_1..H_k$) terpetakan eksplisit ke nama kolom aktual di `data/CODEBOOK.csv`.
- Seluruh interpretasi menjaga batas asosiasional (*repeated cross-section*, bukan panel longitudinal).
