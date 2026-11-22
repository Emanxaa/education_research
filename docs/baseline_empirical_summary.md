# Baseline Empirical & Quality Summary (`J2-T1`)

Ringkasan angka awal terverifikasi dari [`data/master_j2_t1_digital_learning.sqlite`](../data/master_j2_t1_digital_learning.sqlite) dan [`data/qa_audit_report.md`](../data/qa_audit_report.md) sebagai titik berangkat pemodelan **Fase 4**.

---

## 1. Cakupan Sampel & Struktur Desain Survei

* **Total Sampel Rumah Tangga (`fact_household_context`):** `102,538` RT (`2020–2023`, `0` nilai hilang di `20` kolom).
* **Total Siswa Menengah Semua Jalur (`fact_secondary_students`):** `29,802` siswa (`28,556` formal Track A + `1,246` non-formal/SLB).
* **Track B (`2022–2023`, tersedia `ict_literacy` `R812` & `school_sector` `R611`):** `14,063` siswa formal.
* **Struktur Klaster & Desain Survei:**
  * `47` strata per gelombang (rekonstruksi `1:1` dari `R102 x R105`); `2,385–2,415` PSU (`psu_wi1`) per gelombang pada sampel formal.
  * Ukuran klaster `27` Kab/Kota (4 gelombang formal): $\min = 585$, median $= 995$, $\max = 1,512$.
  * Rasio RT dengan $\ge 2$ siswa menengah: **`9.80%`** (`90.20%` tunggal) $\rightarrow$ mendukung model **2-level (`Siswa -> 27 Kab/Kota`)** daripada 3-level RT.
  * **Kish DEFF gabungan (Track A):** `1.660` ($N_{\text{eff}} = 17,199.2$ dari $N = 28,556$); rasio bobot $\max/\min(\text{weind}) = 1,006.9\text{–}2,693.5$.

---

## 2. Temuan Deskriptif Kunci (Terboboti `WEIND`)

### A. Dinamika U-Terbalik Pandemi & Penurunan Pasca-Pandemi
* **Online Learning (`Y1`, Track A):** `55.46%` (`2020`) $\rightarrow$ `81.05%` (`2021`) $\rightarrow$ `66.04%` (`2022`) $\rightarrow$ **`34.80%` (`2023`)** *(di bawah baseline Maret `2020`)*.
* **ICT Literacy (`Y2` / `R812`, Track B):** **`51.84%` (`2022`)** $\rightarrow$ **`42.69%` (`2023`)** (`-9.15` poin persentase / pp).
* **Kuadran Irisan `OL x ICT` (`2022 -> 2023`):**
  * `Both (OL=1 & ICT=1)`: `37.39%` $\rightarrow$ `16.91%`
  * `OL_only (OL=1 & ICT=0)`: `28.65%` $\rightarrow$ `17.89%`
  * `ICT_only (OL=0 & ICT=1)`: `14.45%` $\rightarrow$ `25.78%`
  * `Neither (OL=0 & ICT=0)`: `19.51%` $\rightarrow$ **`39.42%`**

### B. Gradien Ketimpangan Utama (`2023` & Lintas Tahun)
* **Device Divide (`device_tier`):**
  * `Online Learning` `2020–2023`: `PC_Laptop_Tablet` (`72.07% -> 90.17% -> 75.64% -> 43.20%`), `HP_Only` (`49.93% -> 81.05% -> 64.73% -> 33.21%`), `None` (`6.26% -> 13.97% -> 12.55% -> 4.91%`).
  * `ICT Literacy` `2023`: `PC_Laptop_Tablet` (**`67.08%`**) vs `HP_Only` (**`33.65%`**) vs `None` (**`13.87%`**) — jurang `33.43 pp` antara komputer/laptop vs hanya ponsel!
* **Kesenjangan Sosial-Ekonomi (`exp_quintile` Q5 vs Q1):**
  * `Online Learning`: `69.93%` vs `41.70%` (`2020`, `+28.23 pp`); `87.44%` vs `73.40%` (`2021`, `+14.04 pp`); `76.85%` vs `58.12%` (`2022`, `+18.73 pp`); `42.08%` vs `28.69%` (`2023`, `+13.39 pp`).
  * `ICT Literacy`: melebar dari `62.00%` vs `43.42%` (`2022`, `+18.58 pp`) menjadi **`57.06%` vs `30.19%` (`2023`, `+26.87 pp`)**.
* **Perkotaan vs Perdesaan (`r105_urban`):**
  * `Online Learning`: `57.58%` vs `48.02%` (`2020`), `82.14%` vs `76.84%` (`2021`), `68.75%` vs `55.01%` (`2022`), `35.71%` vs `30.70%` (`2023`).
  * `ICT Literacy`: `52.83%` vs `47.81%` (`2022`), `43.98%` vs `36.82%` (`2023`).
* **Sektor & Jenjang (`Track B` `2022 -> 2023` `ICT Literacy`):**
  * `Swasta` vs `Negeri`: `54.79%` vs `49.82%` (`2022`) $\rightarrow$ `44.10%` vs `41.76%` (`2023`).
  * `SMK`: `66.10% -> 48.77%` (`-17.33 pp`), `SMA`: `60.87% -> 51.87%`, `SMP`: `42.55% -> 35.80%`.
* **Disparitas `27` Kab/Kota (`agg_kabkota_wave_summary.csv`):**
  * Rentang `ICT Literacy` `2023`: **`53.58 pp`** (`KOTA SUKABUMI 75.39%` vs `KABUPATEN KARAWANG 21.81%`), dengan `23/27` Kab/Kota menurun dan hanya `4` daerah naik (`SUMEDANG +12.26 pp`, `KOTA BOGOR +10.99 pp`, `KOTA SUKABUMI +5.36 pp`, `MAJALENGKA +3.82 pp`).

### C. Sensitivitas Populasi & *Trimming* Bobot
* `Formal Track A` (`n = 28,556`): `OL_raw = 59.14%`, `OL_trim99 = 59.26%` (selisih `+0.12 pp`), `ICT_22_23 = 47.18%`.
* `Formal + Usia 11–19` (`n = 28,190`): `OL_raw = 59.54%`, `OL_trim99 = 59.65%`, `ICT_22_23 = 47.12%`.
* `Non-Formal / SLB` (`n = 1,246`): `OL_raw = 32.67%`, `ICT_22_23 = 44.21%`.
