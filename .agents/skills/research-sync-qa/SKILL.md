---
name: research-sync-qa
description: >-
  Verifies repository integrity (unittest suite, verify_master_db.py, SHA-256 checksums,
  .gitignore microdata zero-leak check) and synchronizes PROJECT_STATE.md, DECISIONS.md,
  and TODO.md. Use at the start or end of research work sessions, after pipeline edits, or
  before committing changes to Emanxaa/education_research.
---

# Research Sync, Reproducibility & QA Skill

Menjaga kebersihan repositori, proteksi mikrodata BPS RI, dan sinkronisasi status riset di `D:\IPB\ARTS\research_1`.

## Langkah Kerja

1. **Verifikasi Tes & Integritas Pipeline:**
   - Jalankan unit test kontrak kode:
     `python -m unittest discover -s tests -v`
   - Jika `data/master_j2_t1_digital_learning.sqlite` tersedia secara lokal, jalankan:
     `python verify_master_db.py`
     `python data/examples/quickstart_explore.py`
2. **Audit Keamanan Mikrodata & Git (`.gitignore` Guardrail):**
   - Jalankan `git status -uall` dan pastikan **tidak pernah ada** berkas berikut di staging/untracked:
     - `data/*.sqlite`, `data/*.sqlite3`, `data/*.db`, `data/*.parquet`
     - `data/fact_*.csv`, `data/fact_*.csv.gz`, `data/raw/`
     - `.env`, `.gemini/`
   - Pastikan tidak ada path lokal sensitif atau kredensial yang tertulis keras ke skrip publik.
3. **Sinkronkan Dokumen Status Riset:**
   - Perbarui `PROJECT_STATE.md` dengan progres terbaru dan hasil uji yang diverifikasi.
   - Catat keputusan metodologi/teknis baru di `DECISIONS.md` (format tanggal, konteks, pilihan, konsekuensi).
   - Perbarui prioritas di `TODO.md`.

## Verifikasi Wajib
- Semua tes `unittest` lulus dengan 0 kegagalan, `git status` bersih dari mikrodata BPS, dan seluruh file markdown menggunakan tautan relatif yang valid.
