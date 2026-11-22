# Fase 3: Pemodelan Bertahap Multilevel Logistic Regression (*Python vs R Side-by-Side*)

Mengestimasi model bertingkat 2-level (`Siswa Level-1` bersarang dalam `27 Kab/Kota Level-2`) secara sekuensial dari `M0_Null` hingga `M4_Interactions` pada **Track A (`2020–2023`, $N=28{,}556$)** dan **Track B (`2022–2023`, $N=14{,}063$)**, disertai pembanding *design-based* kompleks (`PSU + STRATA + WEIND`).

## Perbandingan Berkas & Estimator Python vs R

| Komponen | Python (`python/`) | R (`r/`) | Catatan Ekuivalensi |
| :--- | :--- | :--- | :--- |
| **Utilitas Pemodelan** | [`modeling_utils.py`](python/modeling_utils.py) | [`modeling_utils.R`](r/modeling_utils.R) | Faktor referensi identik (`Junior_Secondary`, `HP_Only`, `Q1`, `Primary_SD`, `KABUPATEN`) |
| **2-Level Weighted GLMM** | `fit_glmm_ri_ghq()` (`15`-pt Adaptive Gauss-Hermite MLE + L-BFGS-B) | `fit_glmm_ri_r()` (`lme4::glmer` atau `mgcv::gam(..., s(kode_bps, bs="re"), REML)`) | Kedua bahasa memakai bobot terskala Carle (2009) Method A `weind_norm_kab` |
| **Benchmark Survei Kompleks** | `fit_cluster_survey_glm()` (`statsmodels.genmod.GLM` + PSU Huber-White sandwich) | `survey::svyglm(..., family=quasibinomial())` | Menghormati klaster PSU dan pembobotan ekspansi |
| **Track A (`2020–2023`)** | [`01_track_a_multilevel.py`](python/01_track_a_multilevel.py) | [`01_track_a_multilevel.R`](r/01_track_a_multilevel.R) | Mengekspor `*_track_a_{coef,fit,ranef}.csv` ke `tables/` |
| **Track B (`2022–2023`)** | [`02_track_b_ict_literacy.py`](python/02_track_b_ict_literacy.py) | [`02_track_b_ict_literacy.R`](r/02_track_b_ict_literacy.R) | Memodelkan `ict_literacy` & `online_learning` (`school_sector`) |

## Cara Menjalankan Side-by-Side

```bash
# Python:
.venv\Scripts\python.exe phases/fase_03_modeling/python/01_track_a_multilevel.py
.venv\Scripts\python.exe phases/fase_03_modeling/python/02_track_b_ict_literacy.py

# R:
"C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_03_modeling/r/01_track_a_multilevel.R
"C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_03_modeling/r/02_track_b_ict_literacy.R
```
