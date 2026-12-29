---
output:
  pdf_document: default
  html_document: default
---
# The Post-Pandemic Digital Learning Divide: Multilevel Determinants of Online Learning Participation and ICT Literacy Among Secondary Students in West Java

## Abstract

**Problem and aim:** Emergency remote schooling during COVID-19 expanded mobile connectivity across developing regions, yet whether pandemic participation translated into durable post-pandemic ICT literacy remains unclear. This study examines multilevel determinants of online learning participation and ICT literacy among secondary students in West Java, Indonesia, from 2020 to 2023.

**Approach:** We harmonized four repeated cross-sectional waves of Indonesia's National Socio-Economic Survey (SUSENAS March 2020–2023), covering 28,556 formal secondary students across 27 districts/cities in Track A (online learning, 2020–2023) and 14,063 students in Track B (parallel ICT literacy and online learning, 2022–2023). Accounting for complex survey strata and clusters (`Kish DEFF = 1.660`), we estimated Carle-weighted two-level logistic models alongside design-based `survey::svyglm` benchmarks and four sensitivity analyses.

**Findings:** Weighted online learning followed an inverted-U trajectory (55.46% in 2020, 81.05% in 2021, 66.04% in 2022, 34.80% in 2023), while ICT literacy declined from 51.84% to 42.69%. Home internet strongly predicted online learning (`OR = 4.88`), whereas PC/laptop/tablet access dominated ICT literacy (`OR = 3.14`), producing a 33.43-percentage-point gap over phone-only students in 2023. District variance was largely compositional for online learning (`ICC = 0.0064`, `PCV = 66.6%`) but persistent for ICT literacy (`ICC = 0.0429`, `MOR = 1.442`, `PCV = 26.0%`).

**Conclusions:** Smartphone-only connectivity supported emergency attendance but remains insufficient for sustained ICT literacy, underscoring the need for computer provisioning and district-targeted support.

## Contribution and implications

This study provides sub-national, survey-weighted multilevel evidence from Indonesia's largest province showing that pandemic-era remote learning participation and post-pandemic ICT literacy are shaped by distinct digital infrastructures. While home internet connectivity is associated with nearly fivefold higher odds of online learning (`OR = 4.88`), computer or tablet access—rather than smartphone-only connectivity—is associated with more than threefold higher odds of ICT literacy (`OR = 3.14`), with a widening 33.43-percentage-point device gap in 2023. Moreover, school sector (private versus public) shows no statistically significant difference once student resources and household socioeconomic status are controlled, whereas vocational schooling (`OR = 1.38`) and persistent district-level heterogeneity (`MOR = 1.442`) point to the need for device-provisioning policies and district-targeted informatics curriculum investment.

---

## 1. Introduction

The COVID-19 school closures triggered an unprecedented global shift toward remote instruction, accelerating digital connectivity while exposing structural inequities across socioeconomic strata and geographic regions (Bonal & González, 2020; Andrew et al., 2020; Goudeau et al., 2021). Within informatics and computing education, post-pandemic syntheses similarly warn that technological integration and emerging instructional innovations remain constrained by infrastructural inequities and uneven readiness across schools and regions (Bagdonaitė & Dagienė, 2025; Charytanowicz, 2023). Yet empirical evidence on how emergency remote learning evolved after campuses reopened—and whether widespread mobile internet adoption narrowed or widened the deeper divide in student information and communication technology (ICT) skills—remains limited in low- and middle-income settings.

Digital divide scholarship has long distinguished first-level physical connectivity from second-level digital skills and productive usage (Hargittai, 2002; Scheerder et al., 2017). More recent work demonstrates that even where basic internet access approaches ubiquity, inequalities persist along **material access**—specifically the functional gap between personal computers/laptops and mobile-only access (van Deursen & van Dijk, 2019; Pearce & Rice, 2013; Gonzales, 2016). Napoli and Obar (2014) theorized an emerging "mobile internet underclass," arguing that small screens, constrained input interfaces, and limited software affordances restrict smartphone-dependent users from developing advanced digital competencies. In secondary education, meta-analytic and international assessment studies confirm persistent socioeconomic gradients in ICT literacy (Scherer & Siddiq, 2019; Fraillon et al., 2020; Senkbeil, 2023), while classroom studies in *Informatics in Education* show that middle-school digital literacy underpins students' programming self-efficacy and computational thinking (Gümüş et al., 2024).

Indonesia provides a critical, under-examined setting for testing whether mobile-centric emergency connectivity sustains post-pandemic ICT literacy. Indonesia did not participate in IEA ICILS 2018 (Fraillon et al., 2020), and existing domestic studies using Indonesia's National Socio-Economic Survey (SUSENAS) have either examined general household internet access (Setyanti et al., 2025), relied on inter-provincial aggregate tables without multilevel modeling (Zaini & Warka, 2026), or focused on university samples (Halim & Hidayat, 2025; Sunan et al., 2023). None have simultaneously modeled **online learning participation** and **ICT literacy** among secondary school students across pandemic and post-pandemic survey waves while accounting for complex survey design weights and sub-national district clustering.

Focusing on West Java—Indonesia's most populous province with 27 administrative districts and cities (*Kabupaten* and *Kota*)—this study addresses four research questions:

1. **RQ1 (Temporal Trajectory):** How did weighted online learning participation (`2020–2023`) and ICT literacy (`2022–2023`) among formal secondary students evolve from pandemic onset through post-pandemic normalization?
2. **RQ2 (Device vs. Connectivity Mechanisms):** How do home internet access and device tier (`PC/Laptop/Tablet` versus `HP-Only` versus `None`) differ in their associations with online learning participation versus ICT literacy?
3. **RQ3 (Socioeconomic and School Stratification):** To what extent do expenditure quintiles, urban–rural residence, school tier (`SMP/MTs`, `SMA/MA`, `SMK/MAK`), and school sector (`Public` versus `Private`) predict both outcomes after controlling for digital infrastructure?
4. **RQ4 (Spatial Heterogeneity):** How much of the between-district variation across West Java's 27 districts/cities is explained by student and household composition (`PCV`) versus persistent contextual heterogeneity (`ICC` and `MOR`)?

---

## 2. Data and Methods

### 2.1 Data Source, Cross-Wave Harmonization, and Analytic Tracks

Data were drawn from four consecutive March waves (2020–2023) of the **Survei Sosial Ekonomi Nasional (SUSENAS)** conducted by Statistics Indonesia (BPS RI) across all 27 districts/cities of West Java. Because SUSENAS is an annual **repeated cross-sectional survey** rather than a longitudinal student panel, all statistical estimates capture structural associations rather than individual causal trajectories.

Raw household (`KOR Rumah Tangga`), consumption (`Modul KP 4.3`), and individual (`KOR Individu`) modules were linked losslessly 1:1 per wave (`102,538` total households; zero unmatched students) and filtered to respondents actively attending secondary education (`29,802` total secondary students: `28,556` in formal tracks and `1,246` in non-formal/special tracks). Questionnaire schema shifts across waves were harmonized using an explicit crosswalk:

- **Household linking key:** `RENUM` (2020–2021) harmonized to `URUT` (2022–2023).
- **Online learning indicator (`Y1 = online_learning`):** Measured via `R811_B == "B"` (2020–2021) and `R811_H == "H"` (2022–2023), indicating internet use for online/distance learning.
- **School attendance, tier, and sector:** Derived from `R612`/`R613` (2020–2021) and `R610`/`R612` (2022–2023) into `Junior_Secondary` (`SMP/MTs`), `Senior_General` (`SMA/MA`), and `Senior_Vocational` (`SMK/MAK`). School sector (`R611`: Public `Negeri` vs. Private `Swasta`) and ICT literacy (`R812`: learning/studying ICT, `Y2 = ict_literacy`) were introduced by BPS beginning in March 2022.
- **Social assistance crosswalk:** Because BPS inserted an internet-quota subsidy item at `R615` in 2022, `has_kip` and `has_pip` were mapped to `R616`/`R617` in 2020–2022 and `R615`/`R616` in 2023.
- **Survey design reconstruction:** Sampling strata (`strata_code`, 47 strata per wave) in 2023 were reconstructed 1:1 from `int(R102) × 10 + int(R105)` after verifying exact bijective equivalence against explicit `STRATA` codes in earlier waves, alongside primary sampling units (`psu_wi1`, 2,385–2,415 PSUs per wave).

To maximize temporal depth without sacrificing post-pandemic covariate detail, we defined two analytic samples:

- **Track A (`2020–2023`, $N = 28,556$):** Formal secondary students modeling `online_learning` across four waves.
- **Track B (`2022–2023`, $N = 14,063$):** Formal secondary students modeling `ict_literacy` and `online_learning` in parallel with `school_sector`.

### 2.2 Measures

- **Digital infrastructure:** `device_tier` classifies students into `HP_Only` (uses or owns a mobile phone without computer access; reference category), `PC_Laptop_Tablet` (uses desktop PC, laptop, or tablet), and `None` (no phone or computer). Binary indicators capture `internet_at_home` (`R810_A`) and, in sensitivity checks, `internet_at_school` (`R810_D`).
- **Socioeconomic and household controls:** Survey-weighted household per-capita expenditure (`KAPITA`) quintiles (`exp_quintile_f1` poorest [reference] to `exp_quintile_f5` richest; centered linear score `exp_quintile_c = exp_quintile - 3`), household head education (`krt_edu_cat`, harmonized to 5 categories with `0` unknown values, reference `Primary_SD`), female household head (`krt_female`), centered household size (`hh_size_c = hh_size - 4`), and social protection receipt (`has_kip`, `has_pip`).
- **Demographics and spatial context:** Centered student age (`age_c = age - 15`), gender (`female`), urban residence (`r105_urban`), municipality status (`tipe_wilayah`: `Kota` vs. `Kabupaten`), and wave indicators (`y2021`, `y2022`, `y2023` vs. `2020` in Track A; `y2023` vs. `2022` in Track B).

### 2.3 Complex-Survey Multilevel Modeling Strategy

A pre-modeling structural audit revealed that **90.20%** of sampled formal-student households contained only one secondary student (only **9.80%** contained $\ge 2$ students), while district cluster sizes across the 27 districts/cities ranged from $n = 585$ to $1,512$ (median $= 995$). Accordingly, forcing a three-level random intercept at the household level would risk singular covariance fits; we therefore specified a **two-level hierarchy (students nested within 27 districts/cities)** paired with complex-survey variance estimation.

Following **Pfeffermann et al. (1998)**, **Rabe-Hesketh and Skrondal (2006)**, **Asparouhov (2006)**, and **Carle (2009)**, level-1 individual weights (`weind`) were scaled per wave-district cluster (`weind_norm_kab`, Carle Method A, mean $= 1.0$ within each `tahun × kode_bps` cell, maximum numerical deviation $= 2.22 \times 10^{-16}$). The pooled Kish design effect across Track A was `DEFF = 1.660` ($N_{\text{eff}} = 17,199.2$).

Nested blocks were estimated sequentially: `M0_Null` (intercept-only), `M1_Student_School` (demographics, school tier/sector, KIP/PIP), `M2_Device_SES` (+ device tier, home internet, expenditure quintiles, household covariates), `M3_Context_Wave` (+ urban/rural, Kota/Kabupaten, wave fixed effects), and `M4_Interactions` (+ `exp_quintile_c × wave`, `exp_quintile_c × urban`, and `has_computer_device × wave`). To guarantee cross-ecosystem reproducibility, models were estimated side-by-side in **R (`4.6.1`)** via `mgcv::gam(..., s(kode_bps, bs = "re"), method = "REML")` (Wood, 2011) and in **Python (`3.12`)** via 15-point Adaptive Gauss-Hermite Quadrature (`AGHQ-15`, Pinheiro & Bates, 1995), benchmarked against population-average complex-survey GLMs (`survey::svyglm` with Taylor-linearized strata × PSU variance and `lonely.psu = "adjust"`). Between-district heterogeneity was summarized using the latent-scale **Intraclass Correlation Coefficient (`ICC`)**, **Median Odds Ratio (`MOR`)**, and **Proportional Change in Variance (`PCV`)** (Larsen & Merlo, 2005; Merlo et al., 2006).

Diagnostics verified absence of multicollinearity across main-effect blocks (`M1–M3` max VIF $= 2.634 < 5.0$; `M1–M4` max adjusted GVIF $= 2.123$) and evaluated marginal/conditional Mann-Whitney ROC-AUC, Tjur $R^2$, and weighted Brier scores. Four mandatory sensitivity analyses tested robustness on `M3_Context_Wave`: (`S1`) P99-winsorized cluster-scaled weights, (`S2`) typical secondary age restriction 11–19 years ($N = 28,190$ Track A; $N = 13,878$ Track B), (`S3`) inclusion of non-formal/special secondary students ($N = 29,802$ Track A; $N = 14,507$ Track B), and (`S4`) addition of school internet access (`internet_at_school`). Finally, counterfactual **G-computation marginal probabilities** with delta-method standard errors were computed from the Track A `M4` `survey::svyglm` model.

---

## 3. Results

### 3.1 Weighted Trajectories and Bivariate Disparities (RQ1)

Table 1 and Figure 1 summarize survey-weighted trajectories across 2020–2023. Formal secondary student participation in **online learning** exhibited a pronounced **inverted-U trajectory**, rising from **55.46%** (95% CI [53.55, 57.37]) in March 2020 to a pandemic peak of **81.05%** ([79.59, 82.50]) in March 2021, before declining to **66.04%** ([64.14, 67.94]) in 2022 and **34.80%** ([32.72, 36.88]) in 2023—below the 2020 baseline. Concurrently, **ICT literacy** (`R812`, Track B) declined by 9.15 percentage points (pp) from **51.84%** ([49.75, 53.92]) in 2022 to **42.69%** ([40.42, 44.95]) in 2023.

| Indicator (Survey-Weighted) | 2020 ($n=7,410$) | 2021 ($n=7,083$) | 2022 ($n=6,982$) | 2023 ($n=7,081$) |
| :--- | :---: | :---: | :---: | :---: |
| **Online Learning (`Y1`, %)** | **55.46** (0.97) | **81.05** (0.74) | **66.04** (0.97) | **34.80** (1.06) |
| **ICT Literacy `R812` (`Y2`, %)** | — | — | **51.84** (1.06) | **42.69** (1.16) |
| Urban residence (%) | 77.80 (0.50) | 79.36 (0.48) | 80.23 (0.49) | 81.89 (0.49) |
| Device: PC / Laptop / Tablet (%) | 38.46 (0.99) | 22.24 (0.77) | 28.09 (0.90) | 29.96 (0.97) |
| Device: HP-Only (%) | 54.72 (0.97) | 74.74 (0.79) | 68.54 (0.90) | 65.07 (0.99) |
| Device: No HP/PC (%) | 6.83 (0.45) | 3.03 (0.33) | 3.37 (0.30) | 4.97 (0.41) |
| Internet at home (%) | 84.94 (0.61) | 92.70 (0.50) | 90.08 (0.56) | 89.18 (0.64) |
| Internet at school (%) | 50.01 (0.94) | 25.90 (0.93) | 51.34 (1.02) | 54.46 (1.06) |
| Private school sector (%) | — | — | 40.59 (0.94) | 39.51 (0.98) |
| Weighted student population | 3,960,367 | 4,011,053 | 4,001,461 | 4,144,738 |

*Note:* Values represent Taylor-linearized weighted percentages and standard errors (in parentheses) from `r_table1_weighted_descriptive_2020_2023.csv`.

Device composition shifted sharply during the pandemic: while home internet rose to **92.70%** in 2021, `PC/Laptop/Tablet` usage fell from **38.46%** (2020) to **22.24%** (2021) as `HP-Only` reliance surged to **74.74%**, recovering only partially to **29.96%** in 2023. Design-based Wald tests confirmed persistent subgroup disparities (Figure 2). For online learning, the socioeconomic gap (`Q5` vs. `Q1`) peaked at **+28.23 pp** in 2020 (`69.93%` vs. `41.70%`, $p < 0.001$), compressed to **+14.04 pp** in 2021, and persisted at **+18.73 pp** (2022) and **+13.39 pp** (2023, $p < 0.001$). Conversely, for **ICT literacy**, both the SES gap (`Q5` vs. `Q1`: **+18.58 pp** in 2022 to **+26.87 pp** in 2023, `57.06%` vs. `30.19%`) and the device-tier gap (`PC/Laptop` vs. `HP-Only`: **+30.06 pp** in 2022 to **+33.43 pp** in 2023, `67.08%` vs. `33.65%`, $p < 0.001$) widened post-pandemic. Across Track B quadrants from 2022 to 2023, students attaining both outcomes (`OL=1 & ICT=1`) dropped from **37.39%** to **16.91%**, while those attaining neither (`OL=0 & ICT=0`) doubled from **19.51%** to **39.42%**.

![Weighted Online Learning Trends in Track A (2020–2023)](../figures/r_eda_fig1_track_a_trends.png)

![Post-Pandemic Divergence Between Online Learning and ICT Literacy in Track B](../figures/r_eda_fig2_track_b_ict_divides.png)

### 3.2 Multilevel Determinants of Online Learning Participation (Track A, RQ2–RQ4)

Table 2 presents the sequential two-level models for Track A ($N = 28,556$). Cross-language parity between Python (`ClusterGLM`) and R (`survey::svyglm`) on `M3` was exact across all 25 matched coefficients (`max |Δβ| = 0.000000`).

| Predictor / Statistic | M1 Student | M2 +Device/SES | M3 +Context/Wave | M4 +Interactions | M4 SurveyGLM |
| :--- | :---: | :---: | :---: | :---: | :---: |
| Age (centered at 15) | 0.93 [0.91, 0.94]*** | 0.88 [0.87, 0.90]*** | 0.91 [0.89, 0.93]*** | 0.91 [0.89, 0.93]*** | 0.91 [0.88, 0.94]*** |
| Female (ref: Male) | 1.12 [1.07, 1.18]*** | 1.07 [1.02, 1.13]** | 1.08 [1.03, 1.14]** | 1.09 [1.03, 1.15]** | 1.08 [1.01, 1.16]* |
| Senior General (SMA/MA) | 1.51 [1.39, 1.64]*** | 1.36 [1.25, 1.48]*** | 1.20 [1.09, 1.31]*** | 1.19 [1.09, 1.31]*** | 1.17 [1.03, 1.32]* |
| Senior Vocational (SMK/MAK) | 1.64 [1.50, 1.80]*** | 1.48 [1.34, 1.62]*** | 1.36 [1.23, 1.50]*** | 1.35 [1.22, 1.49]*** | 1.35 [1.18, 1.54]*** |
| Device: None (ref: HP-Only) | — | 0.17 [0.14, 0.22]*** | 0.17 [0.14, 0.22]*** | 0.18 [0.14, 0.22]*** | 0.20 [0.15, 0.28]*** |
| Device: PC / Laptop / Tablet | — | 1.40 [1.32, 1.49]*** | 1.66 [1.56, 1.77]*** | 2.39 [2.14, 2.67]*** | 2.23 [1.89, 2.64]*** |
| Internet at home | — | 4.52 [4.08, 5.01]*** | 4.88 [4.38, 5.45]*** | 4.89 [4.38, 5.46]*** | 4.99 [4.22, 5.90]*** |
| Expenditure Q5 (ref: Q1) | — | 1.23 [1.11, 1.36]*** | 1.34 [1.20, 1.49]*** | 1.29 [1.02, 1.64]* | 1.29 [0.94, 1.75] |
| Urban residence (ref: Rural) | — | — | 1.11 [1.03, 1.20]** | 1.11 [1.03, 1.21]** | 1.16 [1.05, 1.29]** |
| Municipality: Kota (ref: Kab.) | — | — | 1.42 [1.24, 1.63]*** | 1.43 [1.25, 1.64]*** | 1.42 [1.26, 1.60]*** |
| Wave 2021 (ref: 2020) | — | — | 3.65 [3.36, 3.97]*** | 4.16 [3.75, 4.61]*** | 4.02 [3.45, 4.68]*** |
| Wave 2022 (ref: 2020) | — | — | 1.50 [1.39, 1.61]*** | 1.86 [1.70, 2.05]*** | 1.87 [1.61, 2.16]*** |
| Wave 2023 (ref: 2020) | — | — | 0.37 [0.34, 0.39]*** | 0.45 [0.41, 0.49]*** | 0.45 [0.39, 0.53]*** |
| PC/Laptop × Wave 2022 | — | — | — | 0.54 [0.45, 0.63]*** | 0.62 [0.49, 0.80]*** |
| PC/Laptop × Wave 2023 | — | — | — | 0.57 [0.48, 0.66]*** | 0.62 [0.48, 0.79]*** |
| Random variance $\tau^2$ | 0.0594 | 0.0416 | 0.0213 | 0.0220 | — |
| ICC / MOR | 0.0177 / 1.262 | 0.0125 / 1.215 | 0.0064 / 1.149 | 0.0066 / 1.152 | — |
| PCV vs. Null (%) | 6.8% | 34.7% | 66.6% | 65.4% | — |
| Conditional ROC-AUC | 0.588 | 0.659 | 0.774 | 0.774 | — |

*Note:* Odds ratios and 95% CIs from `r_table2_apa_track_a.csv` (`M0_Null` $\tau^2 = 0.0637$, `ICC = 0.0190`, `MOR = 1.272`). Models adjust for KIP, PIP, household head education, female household head, and household size (`N = 28,556`). Python `AGHQ-15` yielded consistent variance reduction (`M3` `ICC = 0.0058`, `PCV = 68.8%`). `* p < 0.05, ** p < 0.01, *** p < 0.001`.

In `M3`, **home internet access** showed the largest positive association with online learning (`OR = 4.88 [4.38, 5.45]***`; `M4 SurveyGLM OR = 4.99 [4.22, 5.90]***`), while having **no digital device** predicted severely reduced odds (`OR = 0.17 [0.14, 0.22]***`) and `PC/Laptop/Tablet` access predicted higher odds relative to `HP-Only` (`OR = 1.66 [1.56, 1.77]***`). Both urban residence (`OR = 1.11 [1.03, 1.20]**`) and living in a `Kota` (`OR = 1.42 [1.24, 1.63]***`) were positively associated with online learning, as were `SMK/MAK` (`OR = 1.36`) and `SMA/MA` (`OR = 1.20`) enrollment relative to `SMP/MTs`. In `M4`, negative `PC/Laptop × Wave` interactions in 2022 (`OR = 0.54`) and 2023 (`OR = 0.57`) indicate that the relative computer advantage in online learning attenuated after 2020, even though G-computation predicted probabilities (Figure 4) remained consistently higher for `PC/Laptop/Tablet` than `HP-Only` across every wave (68.68% vs. 51.12% in 2020; 87.14% vs. 79.21% in 2021; 71.38% vs. 64.81% in 2022; 40.54% vs. 33.33% in 2023). Between-district variance in online learning was small in the null model (`ICC = 0.0190`) and **66.6%** explained by individual, device, SES, and wave covariates in `M3` (`ICC = 0.0064`, `MOR = 1.149`).

![G-Computation Predicted Probabilities for Online Learning (Track A)](../figures/r_fig4_predicted_margins.png)

### 3.3 Parallel Determinants of ICT Literacy and Online Learning (Track B, RQ2–RQ4)

Parallel estimation on Track B (`2022–2023`, $N = 14,063$; Table 3) revealed sharply divergent structural drivers between the two outcomes:

| Predictor / Statistic | ICT Literacy `M3` GLMM | ICT Literacy `M3` SurveyGLM | Online Learning `M3` GLMM | Online Learning `M3` SurveyGLM |
| :--- | :---: | :---: | :---: | :---: |
| Age (centered at 15) | 1.09 [1.06, 1.13]*** | 1.07 [1.03, 1.12]** | 0.95 [0.92, 0.98]*** | 0.94 [0.90, 0.98]** |
| Female (ref: Male) | 1.11 [1.03, 1.19]** | 1.10 [1.00, 1.21]* | 1.09 [1.02, 1.18]* | 1.08 [0.98, 1.20] |
| Senior General (SMA/MA) | 1.21 [1.08, 1.37]** | 1.29 [1.10, 1.51]** | 1.06 [0.93, 1.19] | 1.08 [0.91, 1.28] |
| Senior Vocational (SMK/MAK) | 1.38 [1.21, 1.58]*** | 1.45 [1.21, 1.75]*** | 1.13 [0.99, 1.30] | 1.17 [0.97, 1.41] |
| Private sector (ref: Public) | 1.04 [0.96, 1.13] | 1.02 [0.91, 1.14] | 1.07 [0.99, 1.16] | 1.08 [0.96, 1.21] |
| Device: None (ref: HP-Only) | 0.49 [0.38, 0.63]*** | 0.48 [0.34, 0.66]*** | 0.15 [0.11, 0.22]*** | 0.18 [0.11, 0.32]*** |
| Device: PC / Laptop / Tablet | **3.14 [2.87, 3.43]*** | **3.14 [2.73, 3.61]*** | 1.35 [1.23, 1.47]*** | 1.38 [1.21, 1.58]*** |
| Internet at home | 1.23 [1.07, 1.42]** | 1.27 [1.04, 1.55]* | **2.85 [2.45, 3.32]*** | **2.97 [2.33, 3.79]*** |
| Expenditure Q4 / Q5 (ref: Q1) | 1.47*** / 1.35*** | 1.48*** / 1.21 | 1.22** / 1.36*** | 1.20* / 1.26* |
| Urban residence (ref: Rural) | 0.98 [0.88, 1.09] | 0.97 [0.84, 1.13] | 1.18 [1.06, 1.31]** | 1.27 [1.10, 1.46]** |
| Municipality: Kota (ref: Kab.) | 1.38 [1.00, 1.90]* | 1.49 [1.26, 1.76]*** | 1.38 [1.11, 1.72]** | 1.32 [1.13, 1.55]*** |
| Wave 2023 (ref: 2022) | 0.65 [0.60, 0.69]*** | 0.65 [0.57, 0.74]*** | 0.25 [0.24, 0.27]*** | 0.25 [0.22, 0.29]*** |
| Random variance $\tau^2$ | 0.1474 | — | 0.0613 | — |
| ICC / MOR | 0.0429 / 1.442 | — | 0.0183 / 1.266 | — |
| PCV vs. Null (%) | 26.0% | — | 27.4% | — |
| Conditional ROC-AUC | 0.725 | — | 0.735 | — |

*Note:* Selected rows from `r_table3_apa_track_b.csv` ($N = 14,063$). Null models: ICT literacy $\tau^2 = 0.1992$, `ICC = 0.0571`, `MOR = 1.531`; online learning $\tau^2 = 0.0844$, `ICC = 0.0250`, `MOR = 1.319`. Python `AGHQ-15` `M3` yielded `ICC = 0.0394` (`PCV = 29.6%`) for ICT literacy and `ICC = 0.0166` (`PCV = 31.4%`) for online learning.

Whereas home internet dominated online learning (`OR = 2.85` in Track B `M3`), **computer/tablet access (`PC/Laptop/Tablet`)** emerged as the primary correlate of **ICT literacy** (`OR = 3.14 [2.87, 3.43]***` in both GLMM and `SurveyGLM`), dwarfing home internet (`OR = 1.23 [1.07, 1.42]**`). Students in `SMK/MAK` (`OR = 1.38 [1.21, 1.58]***`) and `SMA/MA` (`OR = 1.21 [1.08, 1.37]**`) exhibited significantly higher odds of ICT literacy than `SMP/MTs` students. Crucially, **private versus public school sector** showed no statistically significant association with either ICT literacy (`OR = 1.04 [0.96, 1.13]`) or online learning (`OR = 1.07 [0.99, 1.16]`) after controlling for household SES and devices. Similarly, urban–rural residence became non-significant for ICT literacy (`OR = 0.98 [0.88, 1.09]`) once municipality type (`Kota` `OR = 1.38`), device tier, and SES were accounted for.

Spatial inequality across West Java's 27 districts/cities was substantially more persistent for ICT literacy (`M3` `ICC = 0.0429`, `MOR = 1.442`, `PCV = 26.0%`) than for Track A online learning (`PCV = 66.6%`). Approximately **74%** of between-district variance in ICT literacy remained unexplained by observed student and household covariates (Figures 3 and 5), with raw 2023 district ICT literacy spanning 53.58 pp (`KOTA SUKABUMI` `75.39%` vs. `KABUPATEN KARAWANG` `21.81%`) and `M3` conditional residual odds ratios ranging from overperforming districts such as `KOTA SUKABUMI` (`OR = 2.26 [1.64, 3.11]`) and `KABUPATEN KUNINGAN` (`OR = 1.81 [1.39, 2.35]`) to lagging districts such as `KABUPATEN SUMEDANG` (`OR = 0.50 [0.38, 0.65]`), `KOTA TASIKMALAYA` (`OR = 0.55 [0.41, 0.76]`), and `KABUPATEN BANDUNG BARAT` (`OR = 0.58 [0.45, 0.75]`).

![Spatial Disparity Across 27 Districts/Cities in West Java](../figures/r_eda_fig3_kabkota_27_disparity.png)

![Caterpillar Plot of District Random Intercepts in Track A and Track B](../figures/r_fig5_caterpillar_27_kabkota.png)

### 3.4 Sensitivity Analyses

All core inferences remained robust across `S1–S4`. Under P99-trimmed weights (`S1`), typical-age filtering 11–19 years (`S2`), and inclusion of non-formal students (`S3`), `PC/Laptop/Tablet` odds ratios varied minimally (`1.60–1.79` for Track A online learning; `3.14–3.27` for Track B ICT literacy). When `internet_at_school` was added (`S4`), school internet access showed strong positive associations with both online learning (`OR = 2.31 [2.18, 2.46]***` in Track A; `OR = 2.08 [1.92, 2.25]***` in Track B) and ICT literacy (`OR = 1.40 [1.30, 1.51]***`), while the `PC/Laptop/Tablet` (`OR = 2.97`) and `Q5` (`OR = 1.31`) gradients for ICT literacy remained statistically robust.

---

## 4. Discussion

Using four population-representative survey waves from West Java, this study reveals a post-pandemic structural divergence between **emergency remote participation** and **foundational ICT literacy**. Consistent with pandemic schooling reports in Europe (Bonal & González, 2020; Andrew et al., 2020), online learning surged to 81.05% in 2021 as households expanded home internet (`92.70%`) and relied overwhelmingly on smartphones (`74.74% HP-Only`). Notably, `PC/Laptop/Tablet` usage fell sharply from 38.46% in 2020 to 22.24% in 2021 alongside a steep drop in `internet_at_school` from 50.01% to 25.90% (Table 1). This pattern reflects the loss of routine student access to school computer laboratories during campus closures, which pushed families toward shared or individual smartphones as emergency substitutes. Even after campuses reopened in 2022–2023 and `internet_at_school` rebounded to 54.46%, computer access recovered only partially (29.96%), while online learning fell below 2020 levels (34.80%) and ICT literacy declined by 9.15 pp to 42.69%.

The resulting rise in **post-pandemic digital detachment** is concerning: between 2022 and 2023, the share of formal secondary students engaging in neither online learning nor ICT study (`OL=0 & ICT=0`) doubled from 19.51% to 39.42%, while those attaining both dropped from 37.39% to 16.91%. Extending van Deursen and van Dijk's (2019) material-access framework and Napoli and Obar's (2014) critique of mobile-only access to a middle-income secondary school context (Pearce & Rice, 2013; Gonzales, 2016), our multilevel estimates show why smartphone-centered adaptation did not sustain ICT competence. **Home internet connectivity** strongly predicts remote attendance (`OR = 4.88`), whereas **computer/laptop/tablet access** is the decisive correlate of ICT literacy (`OR = 3.14`), with the raw gap over `HP-Only` peers widening from +30.06 pp in 2022 to +33.43 pp in 2023 (67.08% vs. 33.65%). Smartphones support messaging and video delivery during crisis instruction, yet their restricted interfaces and software environments limit hands-on file management, productivity tools, and computational exercises central to secondary informatics education (Gümüş et al., 2024; Fraillon et al., 2020).

Household structure and gender patterns further illuminate how digital inequities operate inside the home versus at school. Larger household size (`hh_size_c`) was negatively associated with home-based online learning in both Track A (`OR = 0.93 [0.91, 0.96]***`) and Track B (`OR = 0.92 [0.89, 0.95]***`), consistent with **within-household resource dilution**—where siblings compete for shared devices, bandwidth, and study space during remote schooling (Goudeau et al., 2021). By contrast, household size showed no statistically significant association with `ICT Literacy` (`OR = 0.98 [0.95, 1.01]`), suggesting that school-mediated ICT learning is relatively insulated from household crowding once school tier and device access are controlled. Meanwhile, female students exhibited slightly higher odds of both online learning (`OR = 1.08`) and ICT literacy (`OR = 1.11`), indicating that secondary digital exclusion in West Java is structured primarily by socioeconomic resources (Scherer & Siddiq, 2019; Senkbeil, 2023), device capability, and geography rather than gender barriers against girls.

At the institutional and regional levels, our findings separate **compositional sorting** from genuine contextual disparities. The non-significant difference between private and public schools for both ICT literacy (`OR = 1.04 [0.96, 1.13]`) and online learning (`OR = 1.07 [0.99, 1.16]`) indicates that raw private-school advantages (`54.79%` vs. `49.82%` in 2022) largely reflect student socioeconomic and device composition rather than sectoral effectiveness. Conversely, the consistent advantage of vocational (`SMK/MAK`) students (`OR = 1.38` for ICT literacy) and the positive association of school internet (`S4` `OR = 1.40` for ICT literacy; `OR = 2.31` for Track A online learning) underscore the value of structured practical informatics exposure and campus infrastructure. Across West Java's 27 districts/cities, individual and household resources explained two-thirds of spatial variance in online learning (`PCV = 66.6%`), yet **74% of between-district variance in ICT literacy remained unexplained** (`ICC = 0.0429`, `MOR = 1.442`). Between 2022 and 2023, 23 of 27 districts declined in ICT literacy while only four improved (`KABUPATEN SUMEDANG` +12.26 pp, `KOTA BOGOR` +10.99 pp, `KOTA SUKABUMI` +5.36 pp, and `KABUPATEN MAJALENGKA` +3.82 pp), leaving a 53.58 pp spread (`KOTA SUKABUMI` 75.39% vs. `KABUPATEN KARAWANG` 21.81%). Notably, populous industrial regencies such as `KABUPATEN KARAWANG` and `KABUPATEN INDRAMAYU` trailed smaller municipalities (`KOTA SUKABUMI`, `OR = 2.26`), demonstrating that regional economic output alone does not ensure equitable school informatics provision. Closing this divide requires shifting policy beyond generic mobile-quota subsidies toward targeted school computer-laboratory investment in general secondary schools (`SMP/MTs` and `SMA/MA`), household device support for lower-income quintiles, and teacher informatics readiness (Bagdonaitė & Dagienė, 2025) prioritized for lagging districts.

### Limitations

Several limitations warrant caution. First, SUSENAS is an observational repeated cross-section; estimated odds ratios reflect structural associations and cannot establish causal effects, particularly for school internet (`R810_D`), which may reflect simultaneous school-attendance selection. Second, `R812` captures self-reported ICT learning participation rather than performance-based digital competency testing such as ICILS. Third, March 2020 fieldwork overlapped with the initial onset of Indonesian school closures, making 2020 an early-pandemic transition baseline rather than a purely pre-pandemic counterfactual. Finally, district-level contextual covariates beyond administrative status (`Kota` vs. `Kabupaten`)—such as teacher-to-computer ratios or local education budgets—were unavailable in SUSENAS and remain important priorities for future linked administrative studies.

---

## 5. Conclusions

Between 2020 and 2023, secondary students in West Java experienced a sharp pandemic surge and post-pandemic contraction in online learning participation alongside a notable decline in ICT literacy. Survey-weighted two-level models across 27 districts/cities demonstrate that home internet access anchors remote learning participation, whereas PC, laptop, or tablet access—together with vocational schooling, household economic resources, and persistent district-level factors—distinguishes students who acquire ICT literacy from a large mobile-only majority. Sustaining equitable digital competence after the pandemic requires shifting educational policy from smartphone-mediated emergency connectivity toward durable school and household computer access and district-targeted informatics support.

---

## References

1. Andrew, A., Cattan, S., Costa Dias, M., Farquharson, C., Kraftman, L., Krutikova, S., Phimister, A., & Sevilla, A. (2020). Inequalities in children's experiences of home learning during the COVID-19 lockdown in England. *Fiscal Studies*, 41(3), 653–683. https://doi.org/10.1111/1475-5890.12240
2. Asparouhov, T. (2006). General multi-level modeling with sampling weights. *Communications in Statistics - Theory and Methods*, 35(3), 439–460. https://doi.org/10.1080/03610920500476598
3. Bagdonaitė, J., & Dagienė, V. (2025). Artificial intelligence in primary education: A systematic literature review 2020–2025. *Informatics in Education*, 24(4), 697–736. https://doi.org/10.15388/infedu.2025.24
4. Bonal, X., & González, S. (2020). The impact of lockdown on the learning gap: Family and school divisions in times of crisis. *International Review of Education*. https://doi.org/10.1007/s11159-020-09860-z
5. Carle, A. C. (2009). Fitting multilevel models in complex survey data with design weights: Recommendations. *BMC Medical Research Methodology*, 9, 49. https://doi.org/10.1186/1471-2288-9-49
6. Charytanowicz, M. (2023). Online education vs traditional education: Analysis of student performance in computer science using Shapley Additive Explanations. *Informatics in Education*, 22(3), 351–368. https://doi.org/10.15388/infedu.2023.23
7. Fraillon, J., Ainley, J., Schulz, W., Friedman, T., & Duckworth, D. (2020). *Preparing for life in a digital world: IEA International Computer and Information Literacy Study 2018 International Report*. Springer. https://doi.org/10.1007/978-3-030-38781-5
8. Gökkurt-Özdemir, B., Yıldız-Durak, H., Karaoğlan-Yılmaz, F. G., & Yılmaz, R. (2021). The effects of digital concept cartoons and digital concept maps on eliminating middle school students' misconceptions in the mathematics course: An experimental research. *Informatics in Education*, 20(2), 205–229. https://doi.org/10.15388/infedu.2021.10
9. Gonzales, A. L. (2016). The contemporary US digital divide: From initial access to technology maintenance. *Information, Communication & Society*. https://doi.org/10.1080/1369118X.2015.1050438
10. Goudeau, S., Sanrey, C., Stanczak, A., Manstead, A., & Darnon, C. (2021). Why lockdown and distance learning during the COVID-19 pandemic are likely to increase the social class achievement gap. *Nature Human Behaviour*. https://doi.org/10.1038/s41562-021-01212-7
11. Gümüş, M. M., Kukul, V., & Korkmaz, Ö. (2024). Relationships between middle school students' digital literacy skills, computer programming self-efficacy, and computational thinking self-efficacy. *Informatics in Education*, 23(3), 571–592. https://doi.org/10.15388/infedu.2024.20
12. Halim, U., & Hidayat, N. (2025). The sequential levels of the digital divide in the educational domain among Indonesian university students. *INJECT (Interdisciplinary Journal of Communication)*, 10(1), 179–208. https://doi.org/10.18326/inject.v10i1.4427
13. Hargittai, E. (2002). Second-level digital divide: Differences in people's online skills. *First Monday*, 7(4). https://doi.org/10.5210/fm.v7i4.942
14. Larsen, K., & Merlo, J. (2005). Appropriate interpretation of parameters in the logistic regression model with random effects. *European Journal of Epidemiology*, 20(11), 909–918. https://doi.org/10.1007/s10654-005-3038-7
15. Merlo, J., Chaix, B., Ohlsson, H., Beckman, A., Johnell, K., Hjerpe, P., Råstam, L., & Larsen, K. (2006). A brief conceptual tutorial of multilevel analysis in social epidemiology: Using measures of clustering in multilevel logistic regression to investigate contextual phenomena. *Journal of Epidemiology and Community Health*, 60(4), 290–297. https://doi.org/10.1136/jech.2004.029454
16. Napoli, P. M., & Obar, J. A. (2014). The emerging mobile internet underclass: A critique of mobile internet access. *The Information Society*. https://doi.org/10.1080/01972243.2014.944726
17. Pearce, K. E., & Rice, R. E. (2013). Digital divides from access to activities: Comparing mobile and personal computer internet users. *Journal of Communication*. https://doi.org/10.1111/jcom.12045
18. Pfeffermann, D., Skinner, C. J., Holmes, D. J., Goldstein, H., & Rasbash, J. (1998). Weighting for unequal selection probabilities in multilevel models. *Journal of the Royal Statistical Society: Series B (Statistical Methodology)*. https://doi.org/10.1111/1467-9868.00106
19. Pinheiro, J. C., & Bates, D. M. (1995). Approximations to the log-likelihood function in the nonlinear mixed-effects model. *Journal of Computational and Graphical Statistics*, 4(1), 12–35. https://doi.org/10.1080/10618600.1995.10474663
20. Rabe-Hesketh, S., & Skrondal, A. (2006). Multilevel modelling of complex survey data. *Journal of the Royal Statistical Society: Series A (Statistics in Society)*. https://doi.org/10.1111/j.1467-985X.2006.00426.x
21. Scheerder, A., van Deursen, A., & van Dijk, J. (2017). Determinants of internet skills, uses and outcomes: A systematic review of the second- and third-level digital divide. *Telematics and Informatics*, 34(8), 1607–1624. https://doi.org/10.1016/j.tele.2017.07.007
22. Scherer, R., & Siddiq, F. (2019). The relation between students' socioeconomic status and ICT literacy: Findings from a meta-analysis. *Computers & Education*, 138, 13–32. https://doi.org/10.1016/j.compedu.2019.04.011
23. Senkbeil, M. (2023). The early roots of the digital divide: Socioeconomic inequality in children's ICT literacy from primary to secondary schooling. In *Research Handbook on Digital Sociology*. Edward Elgar. https://doi.org/10.4337/9781789906769.00026
24. Setyanti, A. M., Prestianawati, S. A., & Fawwaz, M. (2025). Rural-urban disparities in digital technology access in Indonesia: Evidence from SUSENAS household data. *Jurnal Kommunity Online*, 6(2). https://doi.org/10.15408/jko.v6i2.46031
25. Sunan, A. H. A., Yasmin, A. J., & Harras, K. A. (2023). Use of smartphone as ICT literacy media and learning resources among college students. *Inovasi Kurikulum*, 20(2), 225–238. https://doi.org/10.17509/jik.v20i2.46869
26. van Deursen, A. J. A. M., & van Dijk, J. A. G. M. (2019). The first-level digital divide shifts from inequalities in physical access to inequalities in material access. *New Media & Society*, 21(2), 354–375. https://doi.org/10.1177/1461444818797082
27. Wood, S. N. (2011). Fast stable restricted maximum likelihood and marginal likelihood estimation of semiparametric generalized linear models. *Journal of the Royal Statistical Society: Series B (Statistical Methodology)*, 73(1), 3–36. https://doi.org/10.1111/j.1467-9868.2010.00749.x
28. Zaini, A., & Warka, I. W. (2026). Inter-provincial disparities in students' ICT use in Indonesia: Insights for digital education management. *Acitya Wisesa: Journal of Multidisciplinary Research*, 5(4). https://doi.org/10.56943/jmr.v5i4.1131
