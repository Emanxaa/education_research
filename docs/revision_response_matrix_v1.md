# Response-to-Reviewer Matrix (`REVISI_V0.txt` → `manuscript_v2.qmd`)

Pelacakan 1:1 seluruh **35 poin** kritik dan urutan prioritas dari `D:\JURNAL\RESED\REVISI_V0.txt`.

| # | Kelompok & Masalah Reviewer | Status | Perubahan Konkret & Lokasi Bukti di `v2` |
| :---: | :--- | :---: | :--- |
| 1 | Definisi *ICT literacy* (`R812`) belum sesuai indikator | **Selesai** | Diverifikasi verbatim `KOR 2022/2023` (hlm. 8 + footnote BPS formal/nonformal non-otodidak). Diubah konsisten menjadi **`structured ICT learning participation`** di Judul, Abstrak, RQ, Metode (§2.2, `@tbl-crosswalk`), Figur, Hasil, Diskusi, Keterbatasan, & Kesimpulan. |
| 2 | Klaim *durability* tidak didukung *repeated cross-sectional* | **Selesai** | Hapus seluruh klaim *durable ICT literacy*. Diganti *post-pandemic patterns / divergence* & ditegaskan sebagai perubahan proporsi populasi antartahun (§2.1, Abstrak, Kesimpulan). |
| 3 | Tujuan sosial belum eksplisit | **Selesai** | Integrasi **SDG 4.4, 4.5, 4.a** + **Theory of Change 4-tahap** yang memisahkan tahap terukur (1–2) vs implikasi jangka panjang (3–4) di Pendahuluan & **`@fig-toc`**. |
| 4 | Kontribusi penelitian belum tajam | **Selesai** | Box *Contribution and implications* & Pendahuluan menekankan perbandingan paralel dua outcome, internet rumah vs `PC/Laptop/Tablet`, `R811_K`, komposisi sektor sekolah, & uji spasial Moran's I. |
| 5 | Alasan pemilihan siswa menengah belum kuat | **Selesai** | Justifikasi proporsional (`SMP/MTs`, `SMA/MA`, `SMK/MAK`: kurikulum informatika & vokasi) tanpa klaim superioritas absolut atas SD/PT; batas cakupan disebutkan eksplisit (§1). |
| 6 | Alur RQ1–RQ4 belum menyatu | **Selesai** | RQ1→RQ4 dirumuskan berurutan, dipetakan visual di **`@fig-toc`**, dan dijawab eksplisit 1:1 pada §3.1–§3.4. |
| 7 | Istilah *determinants* berpotensi ditafsirkan kausal | **Selesai** | Judul & naskah memakai **`associated factors`**; definisi eksplisit asosiasi statistik non-kausal, *confounding*, & *reverse causality* (§1, §4.4). |
| 8 | Konsep *digital divide* belum teroperasionalisasi | **Selesai** | Pemisahan eksplisit *first-level* (konektivitas & *material access* perangkat) vs *second-level* (keterampilan), dengan catatan tegas bahwa `R812` bukan tes kompetensi langsung (§1, `@fig-toc`). |
| 9 | Pemilihan periode 2020–2023 belum dijelaskan | **Selesai** | §2.1 menjelaskan Maret 2020 sebagai *early-pandemic transition baseline*, Track A 2020–2023, dan Track B 2022–2023 (ketersediaan `R812`/`R611`). |
| 10 | Dua *analytic tracks* membingungkan | **Selesai** | Ditambahkan **`@tbl-tracks`** (perbandingan Track A vs B: gelombang, *N*, *S3*, outcome, kovariat, dan peran analitik). |
| 11 | Generalisasi terlalu luas | **Selesai** | Konsisten memakai **`sub-national evidence from West Java`**; tidak mengklaim estimasi nasional (§1, §2.1, §4.4, §5). |
| 12 | Harmonisasi variabel kurang transparan | **Selesai** | Ditambahkan **`@tbl-crosswalk`** (`tables/table_crosswalk_susenas_2020_2023.{csv,md}`): kode 2020–2023, *wording shift* `R811_B → R811_H`, perluasan redaksi `R812` 2022→2023, `R610–R617`, `STRATA`, & *missingness = 0*. |
| 13 | Justifikasi sampel formal belum kuat | **Selesai** | Alasan homogenitas jalur formal & implikasi eksklusi nonformal/SLB (`n = 1,246`) dijelaskan di §2.1; hasil `S3` dilaporkan eksplisit di §3.5 & `@tbl-supp`. |
| 14 | Istilah *spatial heterogeneity* belum tepat | **Selesai** | Uji **Global Moran's I** (Queen 27 kab/kota, 9,999 permutasi, paritas `Py ↔ R`): `OL` signifikan ($I=0.277, p=0.022$; Track B $I=0.462, p<0.001$), `R812` **tidak signifikan** ($I=0.095, p=0.320$). Ditambah cek sensitivitas **`mgcv MRF`** (`max core |ΔOR| < 0.6%`). |
| 15 | Level sekolah belum dimodelkan sebagai level tersendiri | **Selesai** | Ditegaskan **model 2-level (`siswa → 27 kab/kota`)**; `school_tier` & `school_sector` adalah atribut level-1 karena ketiadaan ID sekolah di SUSENAS (§2.4, §4.4). |
| 16 | Penjelasan bobot survei & multilevel kurang kuat | **Selesai** | Diperjelas peran bobot, Carle (2009) Method A, strata/PSU, dan perbedaan target inferensial `mgcv`/`AGHQ-15` vs `survey::svyglm` + sitasi @lumley2010 (§2.4). |
| 17 | Interpretasi OR berisiko terlalu substantif | **Selesai** | Ditambahkan **G-computation predicted probabilities & AME (pp)** lengkap 95% CI untuk Track A (`@fig-tracka-m`) **dan Track B** (`@fig-trackb-m`, paritas `Py↔R = 0.0000 pp`). |
| 18 | Interpretasi ICC, MOR, PCV perlu hati-hati | **Selesai** | Didefinisikan presisi di §2.4; PCV disebut *proportional change in variance*, bukan persentase kausal. |
| 19 | Hasil *school sector* non-signifikan berpotensi salah tafsir | **Selesai** | Dilaporkan bahwa tidak ada asosiasi independen pasca-adjustment (AME `+0.46 pp`), tanpa menyimpulkan kualitas setara; dikaitkan ke komposisi SES & bukti `S4` `internet_at_school` (§3.3, §4.2). |
| 20 | Variabel konteks kab/kota terbatas | **Selesai** | Dinyatakan eksplisit sebagai keterbatasan di §4.4 dan agenda integrasi data administratif masa depan. |
| 21 | Pembahasan berisiko mengulang angka | **Selesai** | §4.1–§4.2 dibuka dengan sintesis mekanisme, anomali `SMK/MAK`, *household crowding*, & divergensi regional (bukan membaca ulang tabel). |
| 22 | Mekanisme *smartphone* vs *komputer* belum diuji langsung | **Selesai** | Diposisikan sebagai mekanisme teoretis **dan** dilengkapi uji empiris **`R811_K` (*digital content creation*, `N = 14,063`)**: `2023` `7.63%` PC vs `3.08%` HP; adjusted `OR = 1.82 [1.36, 2.43]***` (§3.5, §4.1). |
| 23 | Implikasi kebijakan belum terpisah dari spekulasi | **Selesai** | §4.3 dipisahkan eksplisit menjadi *Evidence-grounded targeting priorities* vs *Requires future causal/program evaluation*. |
| 24 | SDG & kebijakan Indonesia belum sistematis | **Selesai** | SDG 4.4, 4.5, dan 4.a diintegrasikan ke Pendahuluan & §4.3; ditegaskan data `2020–2023` tidak mengevaluasi program pasca-2023. |
| 25 | Abstrak memuat klaim berlebih | **Selesai** | Abstrak ditulis ulang terakhir: *structured ICT learning*, *repeated cross-sectional*, bahasa asosiasi, Moran's I, `R811_K`, batas Jawa Barat. |
| 26 | Kesimpulan melompat ke kompetensi siswa | **Selesai** | §5 menyimpulkan perubahan proporsi, asosiasi faktor, heterogenitas wilayah, & batas generalisasi Jawa Barat. |
| 27 | Keterbatasan kurang terintegrasi | **Selesai** | §4.4 mengintegrasikan 5 keterbatasan utama (`R812`, `R811_B→H`, *repeated cross-section*, absennya ID sekolah, konteks wilayah & geografis). |
| 28 | Audit referensi 1:1 | **Selesai** | `Gökkurt-Özdemir et al. (2021)` (*orphan*) dihapus; konteks `Bagdonaitė & Dagienė (2025)` & `Gümüş et al. (2024)` dikalibrasi; ditambah `Lumley (2010)`, `Siddiq et al. (2016)`, `Aesaert et al. (2017)`, `UNESCO-UIS SDG 4 (2024)`, & `BPS RI (2023)` di `docs/references.bib`. |
| 29–35 | Urutan Prioritas 1–7 & Final Consistency Check | **Selesai** | Dijalankan sesuai urutan prioritas 1→7; diverifikasi otomatis lewat Fase 5 QA (`QA1–QA13`) & render Quarto `HTML + PDF`. |
