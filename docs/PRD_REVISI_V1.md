# PRD — RESED Revisi V1 (`Emanxaa/education_research` → `docs/`)

**Tanggal:** `2026-12-30`  
**Status:** Disetujui & Dieksekusi  
**Basis Review:** `D:\JURNAL\RESED\REVISI_V0.txt` (35 poin, Kelompok A–G)  
**Target Jurnal:** *Informatics in Education* (*Scopus Q1 Education / Q2 CS, Diamond Open Access*)

---

## 1. Framing GIPO

- **Goals (G):** Menyelesaikan seluruh 35 poin revisi reviewer pada naskah `J2-T1` dengan validitas konstruk berbasis verbatim kuesioner resmi BPS SUSENAS `2020–2023`, uji tambahan berbasis data (`Track B G-Computation AME`, `Global Moran's I` + sensitivitas `mgcv MRF`, dan `R811_K` *Digital Content Creation*), audit referensi 1:1, serta render *single-source* Quarto ke **`docs/manuscript_v2.html`** dan **`docs/manuscript_v2.pdf`**.
- **Input (I):**
  - Repositori `Emanxaa/education_research` (`commit 9aa8a89`, di-clone ke `D:\JURNAL\RESED\education_research`).
  - Draf baseline & review: `D:\JURNAL\RESED\draft_j2_t1.{html,pdf}`, `REVISI_V0.txt`.
  - Kuesioner & mikrodata resmi BPS: `D:\IPB\KULIAH\S1\SD\Tugas\SUSENAS\JAWA BARAT\{2020,2021,2022,2023}\`.
- **Process (P):** Sinkronisasi repo (`Zero-Leak` `.env`/mikrodata) → Crosswalk BPS + `R811_K` → Ekstensi Fase 4 (`Py ↔ R`) → Regenerasi figur 300 DPI + Diagram Konseptual → Drafting `docs/manuscript_v2.qmd` & audit `references.bib` → Ekstensi QA Fase 5 (`QA1–QA13`) → Render Quarto HTML & Typst PDF.
- **Output (O):**
  - `docs/manuscript_v2.qmd`, `docs/references.bib`, `docs/manuscript_v2.html`, `docs/manuscript_v2.pdf`.
  - `docs/revision_response_matrix_v1.md` (pelacakan 35/35 poin).
  - Tabel tambahan di `tables/` (`table_crosswalk_susenas_2020_2023.{csv,md}`, `py_*/r_*_predicted_margins_track_b.csv`, `py_*/r_*_spatial_moran_i.csv`, `r_spatial_mrf_sensitivity.csv`, `py_*/r_*_supplementary_r811k_content_creation.csv`).
  - Figur baru & diperbarui di `figures/` (`fig0_conceptual_framework_toc.{svg,png}`, `r_fig6_track_b_predicted_margins.png`, regenerasi `r_eda_fig1..3`, `r_fig4..5`).

---

## 2. Tata Kelola Konstruk & Istilah Terkunci (*Terminology Lock*)

| Istilah Lama | Istilah Baru Terkunci (`v2`) | Bukti Verbatim Kuesioner BPS |
| :--- | :--- | :--- |
| *ICT literacy* (`Y2`) | **`Structured ICT learning participation`** | `R812` (2022: *"PERNAH BELAJAR TIK"*; 2023: *"SEDANG/PERNAH/BELAJAR TIK"*). Footnote resmi: formal/nonformal ber-kurikulum, **non-otodidak** (MS Office, pemrograman, robotik). Bukan tes kompetensi objektif / SDG 4.4.1. |
| *Durable post-pandemic ICT literacy* | **`Post-pandemic patterns / divergence`** | Desain *repeated cross-sectional*, bukan panel individu. |
| *Multilevel determinants* | **`Multilevel associated factors`** | Data observasional; asosiasi statistik non-kausal. |
| *Spatial heterogeneity* (tanpa uji) | **`Between-district heterogeneity`** (untuk `R812`) & laporan eksplisit **`Global Moran's I`** | `R812` M3 $u_{0j}$: $I = 0.095, p_{\text{perm}} = 0.320$ (non-spasial/idiosinkratik). `Online learning` M3 $u_{0j}$: $I = 0.277, p = 0.022$ (Track A), $I = 0.462, p < 0.001$ (Track B) + cek sensitivitas `mgcv MRF` (`max |ΔOR| <= 2.91%`). |
| *National implications* | **`Sub-national evidence from West Java`** | Cakupan 27 Kabupaten/Kota Provinsi Jawa Barat. |
| *School-level random effect* | **`Two-level model (students in 27 districts)`** | Tidak ada ID sekolah di SUSENAS; `school_tier` & `school_sector` adalah atribut level-1. |

---

## 3. Acceptance Gates

1. `verify_master_db.py`: `16/16 QA PASS`.
2. `Py ↔ R` parity: Track B margins `max |Δest_pct| = 0.0000`, Moran's I & `R811_K` terverifikasi lintas bahasa.
3. Fase 5 audit (`QA1–QA13`): `0 FAIL`, `0 PENDING`, nol orphan references di `references.bib`.
4. Render Quarto: `docs/manuscript_v2.html` & `docs/manuscript_v2.pdf` sukses dengan inspeksi visual bersih.
5. `Zero-Leak`: `git status --ignored -s` memastikan `.env` & mikrodata tetap `!!` (tidak ter-stage).
