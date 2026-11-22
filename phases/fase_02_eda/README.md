# Fase 2: Survey-Weighted EDA & Visualisasi Dasar (*Python vs R Side-by-Side*)

Melaksanakan analisis eksploratif sadar desain survei kompleks (`strata_code`, `psu_wi1`, `weind`) untuk **Track A (`2020–2023`)** dan **Track B (`2022–2023`)**.

## Perbandingan Berkas & Idiom Python vs R

| Langkah / Tugas | Python (`python/`) | R (`r/`) | Padanan Idiom Utama |
| :--- | :--- | :--- | :--- |
| **Utilitas Desain Survei** | [`survey_utils.py`](python/survey_utils.py) | [`survey_utils.R`](r/survey_utils.R) | Taylor linearization manual 5-desimal match $\leftrightarrow$ `survey::svydesign(..., nest = TRUE)` |
| **Skrip / Notebook EDA** | [`01_eda_survey_weighted.ipynb`](python/01_eda_survey_weighted.ipynb) | [`01_eda_survey_weighted.R`](r/01_eda_survey_weighted.R) | `svy_mean_ci()` & `svy_diff_wald_test()` $\leftrightarrow$ `svymean()` & `svycontrast()` |
| **Tabel 1 & Uji Wald** | `tables/table1_weighted_descriptive_2020_2023.csv` | `tables/r_table1_weighted_descriptive_2020_2023.csv` | Paritas identik estimasi titik & 95% CI |
| **Visualisasi 300 DPI** | `matplotlib` + `seaborn` (`eda_fig0..3.png`) | `ggplot2` + `patchwork` (`r_eda_fig1..3.png`) | Palet Okabe-Ito & tipografi bergaya *The Economist / OWID* |

## Cara Menjalankan Side-by-Side

```bash
# Python Jupyter Notebook:
.venv\Scripts\python.exe -m jupyter nbconvert --to notebook --execute phases/fase_02_eda/python/01_eda_survey_weighted.ipynb --inplace

# R Script:
"C:\Program Files\R\R-4.6.1\bin\Rscript.exe" phases/fase_02_eda/r/01_eda_survey_weighted.R
```
