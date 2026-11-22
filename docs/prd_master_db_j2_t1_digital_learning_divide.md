# Product Requirement Document (PRD): Master Database Penelitian `J2-T1`

**Versi:** 1.0  
**Proyek Riset:** *The Post-Pandemic Digital Learning Divide: Multilevel Determinants of Online Learning Participation and ICT Literacy Among Secondary Students in West Java*  
**Target Jurnal:** *Informatics in Education* (Scopus Q1 Education / Q2 CS, Diamond Open Access Rp 0)  
**Periode Data:** 4 Gelombang SUSENAS Maret Jawa Barat (`2020, 2021, 2022, 2023`)  

---

## 1. Goals & Ruang Lingkup (*Goals*)

Membangun satu **Master Database Analitik & Relasional (*Single Source of Truth*)** berbasis SQLite dan CSV/CSV.GZ (serta Parquet opsional bila didukung kebijakan DLL host) yang 100% bersih, terharmonisir lintas tahun, sadar desain survei kompleks (*survey-design-aware*), serta siap langsung dipakai oleh model **Survey-Weighted Multilevel Logistic Regression** (di R `lme4`/`glmmTMB`/`WeMix` maupun Python) tanpa langkah pembersihan ulang.

### Ruang Lingkup Populasi
1. **Populasi Inti (Track A `2020–2023` & Track B `2022–2023`):** Individu berstatus **masih bersekolah** pada jenjang pendidikan menengah di Provinsi Jawa Barat (`27` Kabupaten/Kota), dipisah dengan flag eksplisit antara:
   * **Jalur Formal (`is_formal_secondary = 1`):** `SMP`, `MTs`, `SMA`, `MA`, `SMK`, `MAK`.
   * **Jalur Non-Formal / Khusus (`is_formal_secondary = 0`):** `Paket B`, `SMPLB`, `Paket C`, `SMLB`, `SPM/PDF Wustha & Ulya` (disertakan untuk uji sensitivitas).
   * **Filter Usia Lazim (`is_typical_age_11_19`):** Flag tambahan bagi siswa berusia `11–19` tahun (untuk memisahkan peserta Paket B/C dewasa pada analisis sensitivitas).
2. **Konteks Rumah Tangga (`102.538` RT):** Seluruh rumah tangga sampel SUSENAS Jawa Barat `2020–2023` disimpan pada tabel dimensi/konteks agar penghitungan kuintil pengeluaran riil per gelombang (`KAPITA`) tetap merepresentasikan distribusi populasi Jawa Barat, bukan hanya sub-sampel siswa.

---

## 2. Input & Spesifikasi Crosswalk Lintas Gelombang (`Input`)

### Sumber Data Baku
* **Data Survei Mikro:** `D:\IPB\KULIAH\S1\SD\Tugas\SUSENAS\JAWA BARAT\{2020,2021,2022,2023}\csv\` (`KOR INDIVIDU PART1.csv`, `KOR Rumah Tangga.csv`, `Modul KP BP 4.3.csv`).
* **Referensi Wilayah Resmi:** [master_wilayah.json](file:///d:/IPB/aiels/infografis/catalog/master_wilayah.json) (`27` Kab/Kota Jawa Barat, kode BPS `3201–3279`).

### Tabel Crosswalk Terverifikasi (`2020–2021` vs `2022` vs `2023`)
Berdasarkan audit langsung terhadap header CSV dan metadata layout resmi BPS:

| Konsep Variabel | `2020–2021` | `2022` | `2023` | Aturan Harmonisasi ke Master DB |
| :--- | :--- | :--- | :--- | :--- |
| **Join Key Rumah Tangga** | `RENUM` | `URUT` | `URUT` | Standarisasi menjadi `hh_uid = "{tahun}_{hh_id}"` |
| **Strata Desain Survei** | `STRATA` (`47` strata) | `STRATA` (`47` strata) | *(Omitted di CSV)* | Rekonstruksi deterministik 1:1 via `R102 x R105` (`47` strata) |
| **PSU & Bobot Individu** | `PSU` / `WI1`, `FWT` | `PSU` / `WI1`, `FWT` | `PSU` / `WI1`, `FWT` | `FWT` pada `KOR IND1` = `WEIND` (sum ~49,8–51,0 juta jiwa/thn) |
| **Status Bersekolah** | `R612 == 2` | `R610 == 2` | `R610 == 2` | `2` = Masih bersekolah |
| **Sekolah Negeri / Swasta** | *Tidak tersedia* | `R611` (`1`=Negeri, `2`=Swasta) | `R611` (`1`=Negeri, `2`=Swasta) | `school_sector` (`NULL` di `2020–2021`) |
| **Jenjang Pendidikan** | `R613` (SMP `7,8`; SMA/MA `11,12`; SMK/MAK `13,14`; Paket/SLB `5,6,9,10`) | `R612` (SMP `8,9`; SMA/MA `13,14`; SMK/MAK `15,16`; Paket/SLB/SPM `6,7,10,11,12,17`) | Sama dengan `2022` | Dipetakan ke `school_level`, `school_tier` (`Junior_Secondary`, `Senior_General`, `Senior_Vocational`), & `is_formal_secondary` |
| **Ijazah Tertinggi KRT** | `R615` (`22`=Tdk punya SD, `15–21`=D1–S3) | `R614` (`25`=Tdk punya SD, `18–24`=D1–S3) | Sama dengan `2022` | Dipetakan ke 5 tingkat (`No_Primary`, `Primary_SD`, `Junior_SMP`, `Senior_SMA_SMK`, `Tertiary_Univ`) |
| **KIP & PIP (Pergeseran R615 di 2022!)** | KIP=`R616` (`1,2,5`), PIP=`R617` (`1,5`) | **R615=Subsidi Kuota Internet; KIP=`R616` (`1,2,5`), PIP=`R617` (`1,5`)** | KIP=`R615` (`1,2,5`), PIP=`R616` (`1,5`) | Mapping tahunan eksplisit agar subsidi kuota internet 2022 tidak tertukar sebagai PIP |
| **Online Learning (`Y1`)** | **`R811_B`** (`'B'` vs `''`) | **`R811_H`** (`'H'` vs `''`) | **`R811_H`** (`'H'` vs `''`) | **Kritis:** Di `2020–21`, `R811_H` adalah *e-banking*, sedangkan pembelajaran online ada di `R811_B` |
| **ICT Literacy / Belajar TIK (`Y2`)** | *Tidak tersedia* | `R812` (`1`=Ya, `5`=Tidak) | `R812` (`1`=Ya, `5`=Tidak) | `ict_literacy` (`NULL` di `2020–2021`) |
| **Perangkat TIK Individu** | `R807_A` (`'A'`), `R807_B` (`'B'`), `R807_C` (`'C'`) | Sama | Sama | Biner `1/0` + `has_computer_device` (PC/Laptop/Tablet) + `device_tier` (`None`/`HP_Only`/`PC_Laptop_Tablet`) |

---

## 3. Arsitektur Skema Master Database

Disimpan dalam SQLite (`master_j2_t1_digital_learning.sqlite`) dan ekspor tabular (`CSV` / `CSV.GZ`) di `experiments/j2_t1_digital_learning_divide/data/`:

1. **`dim_wilayah` (`27` baris):** `kode_r102`, `kode_bps` (`3201–3279`), `kode_kemendagri`, `nama_wilayah_std`, `tipe_wilayah` (`KABUPATEN` vs `KOTA`).
2. **`dim_gelombang` (`4` baris):** `tahun` (`2020–2023`), `fase_pandemi`, `join_key_asal`, `catatan_kuesioner`.
3. **`fact_household_context` (`102.538` baris):** Konteks seluruh rumah tangga per gelombang (`hh_uid`, `tahun`, `kode_bps`, `r105_urban`, `strata_code`, `psu_wi1`, `wert`, `kapita`, `log_kapita`, `exp_quintile` [terboboti `wert` per tahun], `hh_size`, `krt_female`, `krt_edu_cat`, `rt_has_computer_r2001f`, `has_pkh`).
4. **`fact_secondary_students` (Tabel Analitik Inti):** Siswa menengah aktif (`2020–2023`) dengan seluruh variabel dependen (`online_learning`, `ict_literacy`), independen level-1/2/3, bobot (`weind`, `weind_norm_wave`, `weind_norm_kab`, `weind_trim_p99`), dan flag analisis (`in_track_a_formal`, `in_track_b_formal`, `n_sec_students_in_hh`).
5. **`agg_kabkota_wave_summary` (`108` baris = `27` Kab/Kota $\times$ `4` Tahun):** Prevalensi terboboti `online_learning`, `ict_literacy` (`2022–2023`), `has_computer_device`, serta jumlah sampel & *effective sample size* (Kish $N_{\text{eff}}$) per wilayah-tahun.
6. **`qa_audit_log`:** Catatan hasil pemeriksaan otomatis (PASS/FAIL, nilai observasi, ambang batas).

---

## 4. Kriteria Sukses (*Success Criteria*)

| ID | Kriteria Sukses | Target Ambang Batas |
| :--- | :--- | :--- |
| **SC-1** | **Integritas Join Relasional** | `0` baris yatim (*orphan rows*) pada join siswa $\rightarrow$ rumah tangga $\rightarrow$ wilayah; cakupan wilayah `27/27` Kab/Kota di seluruh `4` gelombang (`108` sel). |
| **SC-2** | **Konservasi Bobot Populasi** | Total bobot `sum(wert)` & total penduduk `KOR IND` cocok 100% dengan baseline BPS per gelombang; setiap siswa memiliki `weind > 0`, `kapita > 0`, dan `mean(weind_norm_wave) == 1.0`. |
| **SC-3** | **Validitas Domain & Crosswalk** | `0` pelanggaran kontrak Pydantic: `online_learning ∈ {0, 1}`, `ict_literacy` 100% `NULL` di `2020–2021` dan 100% `{0, 1}` di `2022–2023`; distribusi `has_kip` dan `has_pip` di `2022` konsisten (tidak tertukar). |
| **SC-4** | **Kelayakan Struktur Multilevel** | `student_uid` unik 100%; ukuran sampel per sel kab/kota memadai; proporsi RT dengan $\ge 2$ siswa menengah dilaporkan eksplisit untuk memvalidasi pilihan model **2-level vs 3-level**. |
| **SC-5** | **Plausibilitas Empiris Lintas Gelombang** | Prevalensi terboboti *Online Learning* membentuk pola pandemi masuk akal (naik ke puncak `2021`, turun pada `2022–2023`), serta gradien `Kota > Desa` dan `Kuintil 5 > Kuintil 1` konsisten tanpa `NaN`/`Inf`. |
| **SC-6** | **Efisiensi *Lazy Loading* & Portabilitas** | Eksekusi ETL membaca **hanya kolom terpilih** (tanpa memuat >200 kolom tak terpakai) dengan waktu proses `< 30 detik` dan menghasilkan SQLite + CSV/CSV.GZ + Data Dictionary + Laporan QA. |

---

## 5. Cara Evaluasi (*4-Tier Evaluation Framework*)

1. **Tier 1 — Validasi Kontrak Skema (*Pydantic v2*):** Memverifikasi tipe data, rentang nilai, dan larangan nilai hilang pada kolom wajib di tiap baris `fact_secondary_students` (sampel & agregat).
2. **Tier 2 — Uji Invarian SQL & Integritas Relasional:** Query SQLite pasca-build untuk mengecek `FOREIGN KEY` secara logis, duplikat kunci primer, konservasi bobot, dan kesesuaian jumlah baris antar-tabel.
3. **Tier 3 — Uji Konsistensi *Crosswalk* & Plausibilitas Tren:** Membandingkan prevalensi terboboti antar gelombang, antar jenjang (`SMP`/`SMA`/`SMK`), antar sektor (`Negeri`/`Swasta`), serta mengecek arah korelasi awal (`Kuintil`, `Perangkat`, `Kota/Desa`).
4. **Tier 4 — Diagnostik Kesiapan Model Multilevel:** Menghitung distribusi ukuran klaster per Kab/Kota (`min/median/max`), rasio RT dengan $>1$ siswa menengah, dan *Design Effect* (DEFF Kish berbasis bobot `weind`) untuk memastikan model logistik multilevel tidak mengalami *singular fit*.

---

## 6. Penanganan Kendala & Mitigasi Risiko (*Failure Modes*)

| Potensi Kendala | Dampak Jika Diabaikan | Strategi Penanganan di Pipeline |
| :--- | :--- | :--- |
| **Pergeseran nomor variabel `2020–21` vs `2022–23`** (`R811_B/H`, `R612/610`, `R613/612`, `R615/614`) | Sampel 2020–2021 bernilai nol atau keliru membaca *e-banking* sebagai belajar online | Mapping eksplisit berbasis kamus tahun (`YEAR_SCHEMA_MAP`) yang diaudit oleh Tier 3 QA. |
| **Tertukarnya kode KIP/PIP & munculnya `R615` subsidi kuota di 2022** | Efek bantuan PIP tercampur subsidi kuota internet pada gelombang 2022 | Konfigurasi `2022` secara khusus: `kip_col='R616'`, `pip_col='R617'` (diverifikasi via metadata XLS & rentang prevalensi wajar 10–25%). |
| **Hilangnya kolom `STRATA` di CSV `2023`** | Error saat membangun desain survei bertingkat `2020–2023` | Rekonstruksi deterministik `strata_code = R102*10 + R105` (terbukti 1:1 menghasilkan tepat `47` strata di `2020–2022`). |
| **Encoding karakter/kosong pada variabel ICT (`'A','B','C','H'` vs `''`)** | Gagal parsing `int()` atau salah mengira kosong sebagai `NaN` error | Seluruh CSV dibaca dengan `dtype=str` pada kolom terpilih (`usecols`), lalu dipetakan eksplisit ke `1/0` biner yang aman. |
| **Bobot individu ekstrem (`weind` tinggi)** | Ketidakstabilan estimasi *pseudo-likelihood* multilevel | Disimpan `weind` asli, `weind_norm_wave`, `weind_norm_kab`, serta `weind_trim_p99` (*winsorized* persentil 99 per gelombang) untuk uji sensitivitas. |
| **Siswa jalur kesetaraan dewasa (`Paket B/C`) mencemari usia remaja** | Rentang usia meluas >25 tahun dan mengaburkan definisi siswa menengah | Disediakan flag `is_formal_secondary` dan `is_typical_age_11_19` sehingga subset analisis dapat dipilih secara bersih dan transparan. |
