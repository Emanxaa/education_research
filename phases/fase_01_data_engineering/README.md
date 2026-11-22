# Fase 1: Data Engineering, Crosswalk & QA Audit (*Python vs R Side-by-Side*)

Membangun Master Database relasional [`data/master_j2_t1_digital_learning.sqlite`](../../data/master_j2_t1_digital_learning.sqlite) dari mikrodata mentah SUSENAS Maret `2020–2023` menggunakan *lazy column projection* dan kontrak validasi `16/16` QA checks.

## Perbandingan Berkas & Idiom Python vs R

| Langkah / Tugas | Python (`python/`) | R (`r/`) | Padanan Idiom Utama |
| :--- | :--- | :--- | :--- |
| **Build Master DB** | [`01_build_master_db.py`](python/01_build_master_db.py) | [`01_build_master_db.R`](r/01_build_master_db.R) | `pd.read_csv(..., usecols=..., dtype=str)` $\leftrightarrow$ `data.table::fread(..., select=..., colClasses="character")` |
| **Join 1:1 RT + KP + KRT** | `df.merge(..., validate="one_to_one")` | `dplyr::inner_join(...)` + cek `nrow` | Konservasi jumlah baris tanpa duplikasi |
| **Kuintil Terboboti `WERT`** | `weighted_quintile()` (`np.argsort` + `np.cumsum`) | `weighted_quintile_vec()` (`order(..., method="radix")` + `cumsum`) | Batas kumulatif identik $\lfloor 5\,C_r - 10^{-12}\rfloor + 1$ |
| **Skala Bobot Carle (2009)** | `df_s.groupby("kode_bps")["weind"].transform("mean")` | `group_by(kode_bps) %>% mutate(weind / mean(weind))` | Menghasilkan `weind_norm_kab` rata-rata `1.0` per klaster |
| **Ekspor Relasional & QA** | `sqlite3` + `Pydantic v2` + `sync_repo_metadata()` | `DBI`/`RSQLite` + `stopifnot()` (`16` QA assertions) | Validasi paritas populasi `0.024 jiwa` & nol orphan |
| **Verifikasi Pasca-Build** | [`02_verify_master_db.py`](python/02_verify_master_db.py) | [`02_verify_master_db.R`](r/02_verify_master_db.R) | Paritas SQLite vs CSV, FK, Track A/B |

## Cara Menjalankan Side-by-Side

```bash
# Python (di root repo atau langsung di folder fase):
python build_master_db.py
python verify_master_db.py

# R (uji paralel ke folder sementara tanpa mengubah checksum data/ utama):
"C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_01_data_engineering/r/01_build_master_db.R --out-dir=data_r_check
"C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_01_data_engineering/r/02_verify_master_db.R --data-dir=data_r_check
```
