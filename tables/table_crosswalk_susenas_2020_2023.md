| Variable Group | Harmonized Variable | 2020 | 2021 | 2022 | 2023 | Shift & Comparability Note |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| Linking Key | `hh_key` / `art_key` | `RENUM` / `R401` | `RENUM` / `R401` | `URUT` / `R401` | `URUT` / `R401` | Lossless 1:1 join per wave (0 unmatched). |
| Survey Design | `strata_code` | `STRATA` | `STRATA` | `STRATA` | `int(R102)*10 + int(R105)` | 47 strata/wave; 1:1 bijective equivalence verified. |
| Survey Design | `psu_wi1` / `weind` | `WI1` / `WEIND` | `WI1` / `WEIND` | `WI1` / `WEIND` | `WI1` / `WEIND` | Carle (2009) Method A (`weind_norm_kab`), Kish DEFF = 1.660. |
| **Outcome Y1** | `online_learning` | `R811_B == 'B'` | `R811_B == 'B'` | `R811_H == 'H'` | `R811_H == 'H'` | **Wording shift (2021→2022):** *"Mendapatkan informasi untuk proses pembelajaran"* → *"Pembelajaran online"*. Drop 2022→2023 (66.04%→34.80%) under **identical** `R811_H`. |
| **Outcome Y2** | `structured_ict_learning` (DB: `ict_literacy`) | — | — | `R812` | `R812` | **Not objective ICT literacy!** Formal/non-formal curriculum-based ICT study (excl. self-taught). 2023 broadened *"pernah"* → *"sedang/pernah"*, yet fell −9.15 pp. Skip: `R808=5 → 812`. |
| Mechanism (Supp.) | `digital_content_creation` | — | — | `R811_K` | `R811_K` | *"Pembuatan konten digital"* (cloud storage, online docs/sheets/slides). Supplementary Track B mechanism check. |
| Digital Access | `device_tier` | `R801/802, R807, R809` | `R801/802, R807, R809` | `R801/802, R807, R809` | `R801/802, R807, R809` | Hierarchy: `PC_Laptop_Tablet` > `HP_Only` (ref) > `None`. Identical 2020–2023. |
| Digital Access | `internet_at_home` / `school` | `R810_A` / `R810_D` | `R810_A` / `R810_D` | `R810_A` / `R810_D` | `R810_A` / `R810_D` | Non-internet users coded 0. `R810_D` tested only in S4. |
| Schooling | `attending` / `school_tier` | `R612` / `R613` | `R612` / `R613` | `R610` / `R612` | `R610` / `R612` | Level codes shifted +1/+2 in 2022 (SPM/PDF insertion). Non-formal/SLB (*n* = 1,246) tested in S3. |
| Schooling | `school_sector` | — | — | `R611` | `R611` | `1 = Negeri` (Public, ref), `2 = Swasta` (Private). Track B only. |
| Social Assist. | `has_kip` / `has_pip` | `R616` / `R617` | `R616` / `R617` | `R616` / `R617` | `R615` / `R616` | 2022 inserted `R615` (internet quota subsidy); 2023 removed it, shifting KIP/PIP. |
| Household SES | `exp_quintile_f` / `krt_edu_cat` | `KAPITA` / `R613–615` | `KAPITA` / `R613–615` | `KAPITA` / `R612–614` | `KAPITA` / `R612–614` | Survey-weighted within-wave expenditure quintiles; 5-level head education (0 missing). |
