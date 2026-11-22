# Fase 5: Manuscript QA & Publication Pre-Flight Audit (Python ↔ R Side-by-Side)

Folder ini memastikan naskah target **`Informatics in Education`** (*Vilnius University*, Scopus Q1 Education / Q2 CS) lolos seluruh gerbang verifikasi empiris dan redaksional sebelum pengiriman (*submission*).

## Pemetaan Skrip Python vs R

| Tugas Audit | Skrip Python (`python/`) | Skrip R (`r/`) | Output di `tables/` |
| :--- | :--- | :--- | :--- |
| Audit Kelengkapan, Konvergensi, Paritas `Py vs R`, VIF < 5, Format Abstrak/DOI & Lint Non-Kausal | [`01_manuscript_qa_audit.py`](python/01_manuscript_qa_audit.py) | [`01_manuscript_qa_audit.R`](r/01_manuscript_qa_audit.R) | `py_manuscript_qa_audit.csv` / `r_manuscript_qa_audit.csv` |

## Cara Menjalankan

```powershell
# Mode diagnostik prapenerbitan (exit 0 bila seluruh tabel/model sehat, status PENDING jika manuscript/ belum berisi draf)
.venv\Scripts\python.exe phases/fase_05_manuscript_audit/python/01_manuscript_qa_audit.py
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_05_manuscript_audit/r/01_manuscript_qa_audit.R

# Mode ketat (setelah draf manuscript/*.md selesai — gagal jika masih ada PENDING/FAIL)
.venv\Scripts\python.exe phases/fase_05_manuscript_audit/python/01_manuscript_qa_audit.py --strict
& "C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_05_manuscript_audit/r/01_manuscript_qa_audit.R --strict
```

## Gerbang Standar *Informatics in Education*
1. **Abstrak Terstruktur (150–250 kata):** Memuat subjudul wajib *Problem and aim*, *Approach*, *Findings*, *Conclusions*.
2. **Kotak *Contribution and implications* ($\le 150$ kata):** Merangkum implikasi riset secara ringkas tanpa klaim kausal berlebihan.
3. **Konsistensi Angka & Kebersihan DOI:** Memverifikasi angka `N=28,556` (Track A), `N=14,063` (Track B), batas `VIF < 5.0`, konvergensi model, serta kevalidan format `https://doi.org/10.*`.
