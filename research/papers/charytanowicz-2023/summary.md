# Ekstraksi 4-Tahap — Charytanowicz (2023)

- **Sitasi:** Charytanowicz, M. (2023). Online Education vs Traditional Education: Analysis of Student Performance in Computer Science using Shapley Additive Explanations. *Informatics in Education*, 22(3), 351–368.
- **DOI Terverifikasi:** https://doi.org/10.15388/infedu.2023.23

## 1. Masalah & Konteks
Mengevaluasi perbedaan performa mahasiswa ilmu komputer antara pembelajaran tatap muka, daring penuh, dan *hybrid* sepanjang periode 2019–2022 pasca-pergeseran pandemi.

## 2. Metode Statistik & Desain Survei
Pemodelan *machine learning* (`XGBoost`) yang dipadukan dengan nilai **SHAP** (*Shapley Additive exPlanations*) untuk menginterpretasikan kontribusi prediktor terhadap nilai ujian akhir.

## 3. Dataset & Definisi Variabel
`1,827` skor ujian akhir mahasiswa Computer Science (2019–2022) beserta mode pembelajaran (*face-to-face*, *online*, *hybrid*) dan variabel aktivitas mahasiswa.

## 4. Temuan Kunci, Keterbatasan, & Celah untuk `J2-T1`
- **Temuan:** Variasi performa antar-mode belajar relatif moderat (dalam kisaran 10%), dengan kerja/usaha individual mahasiswa lebih menentukan dibanding sekadar mode penyampaian.
- **Relevansi & Celah `J2-T1`:** Menjadi pembanding utama di *Informatics in Education*: pada pendidikan tinggi ilmu komputer di Eropa akses perangkat sudah relatif seragam, sedangkan pada **siswa sekolah menengah di Jawa Barat**, akses `online_learning` dan `ict_literacy` sangat terstratifikasi oleh `internet_at_home`, `PC/Laptop`, SES, dan kabupaten/kota.
