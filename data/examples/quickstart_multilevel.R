#The Post-Pandemic Digital Learning Divide: Multilevel Determinants of Online Learning Participation and ICT Literacy Among Secondary Students in West Java
#Ketimpangan pembelajaran daring dan literasi TIK antarsiswa kota-desa serta antar-kabupaten selama hingga pasca-pandemi COVID-19.
# ==============================================================================
# Quickstart R Script: J2-T1 Multilevel Survey Modeling Template
# Data: master_j2_t1_digital_learning.sqlite (SUSENAS Jawa Barat 2020-2023)
# ==============================================================================
# Paket yang dibutuhkan:
# install.packages(c("DBI", "RSQLite", "dplyr", "survey", "lme4", "performance"))

library(DBI)
library(RSQLite)
library(dplyr)
library(survey)
library(lme4)
library(performance)

# Sesuaikan path jika dijalankan dari direktori root data/
db_path <- if (file.exists("master_j2_t1_digital_learning.sqlite")) {
  "master_j2_t1_digital_learning.sqlite"
} else {
  "../master_j2_t1_digital_learning.sqlite"
}

con <- dbConnect(RSQLite::SQLite(), db_path)

# 1. Muat Track A (2020-2023, Formal) & Track B (2022-2023, Formal)
df_a <- dbGetQuery(con, "SELECT * FROM fact_secondary_students WHERE in_track_a_formal = 1") %>%
  mutate(
    tahun_f     = factor(tahun, levels = c(2020, 2021, 2022, 2023)),
    kode_bps    = factor(kode_bps),
    school_tier = factor(school_tier, levels = c("Junior_Secondary", "Senior_General", "Senior_Vocational")),
    device_tier = factor(device_tier, levels = c("None", "HP_Only", "PC_Laptop_Tablet")),
    exp_quint_f = factor(exp_quintile),
    krt_edu_cat = factor(krt_edu_cat, levels = c("No_Primary", "Primary_SD", "Junior_SMP", "Senior_SMA_SMK", "Tertiary_Univ"))
  )

df_b <- df_a %>%
  filter(in_track_b_formal == 1) %>%
  mutate(
    tahun_f       = factor(tahun, levels = c(2022, 2023)),
    school_sector = factor(school_sector, levels = c("Negeri", "Swasta"))
  )

dbDisconnect(con)

# 2. Estimasi Deskriptif Berbasis Desain Survei Kompleks (survey package)
options(survey.lonely.psu = "adjust")
des_a <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = df_a, nest = TRUE)
print(svyby(~online_learning, ~tahun_f + r105_urban, des_a, svymean, vartype = c("se", "ci")))

# 3. Model Multilevel 2-Level (Siswa -> 27 Kab/Kota) Track A
# Catatan: Gunakan weind_norm_kab (Carle 2009) atau weind_norm_wave sebagai bobot level-1;
# bandingkan estimasi unweighted vs weighted (disarankan juga glmmTMB / WeMix untuk level-1 scaled weights).
m0_null <- glmer(
  online_learning ~ 1 + (1 | kode_bps),
  data = df_a, family = binomial(link = "logit")
)
print(performance::icc(m0_null))

#m4_full <- glmer(
#  online_learning ~ age + female + school_tier + device_tier + internet_at_home +
#    internet_at_school + exp_quint_f + krt_edu_cat + has_pip +
#    r105_urban + tahun_f + exp_quint_f:r105_urban + exp_quint_f:tahun_f +
#   (1 | kode_bps),
# data = df_a,
# family = binomial(link = "logit"),
# weights = weind_norm_kab,
# control = glmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 2e5))
#)
#summary(m4_full)


#alternatif
# install.packages("glmmTMB")
library(glmmTMB)

df_a$age_z <- as.numeric(scale(df_a$age))

m4_full_tmb <- glmmTMB(
  online_learning ~ age_z + female + school_tier + device_tier + internet_at_home +
    internet_at_school + exp_quint_f + krt_edu_cat + has_pip +
    r105_urban + tahun_f + exp_quint_f:r105_urban + exp_quint_f:tahun_f +
    (1 | kode_bps),
  data = df_a,
  family = binomial(link = "logit"),
  weights = weind_norm_kab,
  control = glmmTMBControl(parallel = 4) # Sesuaikan dengan jumlah core CPU laptop/PC Anda
)
summary(m4_full_tmb)



#########################################################################
# ==============================================================================
# Full R Script: J2-T1 Multilevel Survey Modeling (Track A & Track B)
# Data: master_j2_t1_digital_learning.sqlite (SUSENAS Jawa Barat 2020-2023)
# ==============================================================================
# Pastikan seluruh paket berikut sudah terinstal:
# install.packages(c("DBI", "RSQLite", "dplyr", "survey", "lme4", "glmmTMB",
#                     "performance", "broom.mixed", "marginaleffects", "modelsummary"))

library(DBI)
library(RSQLite)
library(dplyr)
library(survey)
library(lme4)
library(glmmTMB)
library(performance)
library(broom.mixed)
library(marginaleffects)
library(modelsummary)

# ------------------------------------------------------------------------------
# TAHAP 1: KONEKSI DATABASE & PERSIAPAN DATA (DARI KODE AWAL)
# ------------------------------------------------------------------------------
db_path <- if (file.exists("master_j2_t1_digital_learning.sqlite")) {
  "master_j2_t1_digital_learning.sqlite"
} else {
  "../master_j2_t1_digital_learning.sqlite"
}

con <- dbConnect(RSQLite::SQLite(), db_path)

# Muat Track A (2020-2023, Formal)
df_a <- dbGetQuery(con, "SELECT * FROM fact_secondary_students WHERE in_track_a_formal = 1") %>%
  mutate(
    tahun_f     = factor(tahun, levels = c(2020, 2021, 2022, 2023)),
    kode_bps    = factor(kode_bps),
    school_tier = factor(school_tier, levels = c("Junior_Secondary", "Senior_General", "Senior_Vocational")),
    device_tier = factor(device_tier, levels = c("None", "HP_Only", "PC_Laptop_Tablet")),
    exp_quint_f = factor(exp_quintile),
    krt_edu_cat = factor(krt_edu_cat, levels = c("No_Primary", "Primary_SD", "Junior_SMP", "Senior_SMA_SMK", "Tertiary_Univ")),
    age_z       = as.numeric(scale(age))
  ) %>%
  group_by(kode_bps) %>%
  mutate(
    # Variabel Kontekstual Level-2 (agregat berbobot per Kabupaten/Kota)
    kab_internet_cov = weighted.mean(internet_at_home, w = weind, na.rm = TRUE),
    kab_pc_cov       = weighted.mean(device_tier == "PC_Laptop_Tablet", w = weind, na.rm = TRUE)
  ) %>%
  ungroup() %>%
  mutate(
    kab_internet_cov_z = as.numeric(scale(kab_internet_cov)),
    kab_pc_cov_z       = as.numeric(scale(kab_pc_cov))
  )

# Muat Track B (2022-2023, Formal + Sektor Sekolah)
df_b <- df_a %>%
  filter(in_track_b_formal == 1) %>%
  mutate(
    tahun_f       = factor(tahun, levels = c(2022, 2023)),
    school_sector = factor(school_sector, levels = c("Negeri", "Swasta")),
    age_z         = as.numeric(scale(age))
  )

dbDisconnect(con)

# ------------------------------------------------------------------------------
# TAHAP 2: ESTIMASI DESKRIPTIF DESAIN SURVEI KOMPLEKS (DARI KODE AWAL)
# ------------------------------------------------------------------------------
options(survey.lonely.psu = "adjust")
des_a <- svydesign(ids = ~psu_wi1, strata = ~strata_code, weights = ~weind, data = df_a, nest = TRUE)
print(svyby(~online_learning, ~tahun_f + r105_urban, des_a, svymean, vartype = c("se", "ci")))

# ------------------------------------------------------------------------------
# TAHAP 3: PEMBANGUNAN MODEL BERTAHAP (NESTED MODELS - TRACK A)
# ------------------------------------------------------------------------------
ctrl <- glmmTMBControl(parallel = 4) # Sesuaikan dengan jumlah core CPU laptop Anda

# M0: Null Model (hanya random intercept kab/kota)
m0_null <- glmmTMB(
  online_learning ~ 1 + (1 | kode_bps),
  data = df_a, family = binomial("logit"), weights = weind_norm_kab, control = ctrl
)
print(performance::icc(m0_null))

# M1: Demografi, Jenjang Sekolah, Wilayah, & Tren Waktu
m1_demo <- glmmTMB(
  online_learning ~ age_z + female + school_tier + r105_urban + tahun_f +
    (1 | kode_bps),
  data = df_a, family = binomial("logit"), weights = weind_norm_kab, control = ctrl
)

# M2: + Status Sosial Ekonomi & Bantuan
m2_ses <- glmmTMB(
  online_learning ~ age_z + female + school_tier + r105_urban + tahun_f +
    exp_quint_f + krt_edu_cat + has_pip +
    (1 | kode_bps),
  data = df_a, family = binomial("logit"), weights = weind_norm_kab, control = ctrl
)

# M3: + Infrastruktur Digital
m3_ict <- glmmTMB(
  online_learning ~ age_z + female + school_tier + r105_urban + tahun_f +
    exp_quint_f + krt_edu_cat + has_pip +
    device_tier + internet_at_home + internet_at_school +
    (1 | kode_bps),
  data = df_a, family = binomial("logit"), weights = weind_norm_kab, control = ctrl
)

# M4: + Interaksi Ekonomi x Tahun (Model Utama Parsimonious)
m4_inter <- glmmTMB(
  online_learning ~ age_z + female + school_tier + r105_urban + tahun_f +
    exp_quint_f + krt_edu_cat + has_pip +
    device_tier + internet_at_home + internet_at_school +
    exp_quint_f:tahun_f +
    (1 | kode_bps),
  data = df_a, family = binomial("logit"), weights = weind_norm_kab, control = ctrl
)

# ------------------------------------------------------------------------------
# TAHAP 4: VARIABEL KONTEKSTUAL LEVEL-2 & RANDOM SLOPES (TRACK A)
# ------------------------------------------------------------------------------
# M5: Menambahkan variabel kontekstual tingkat Kabupaten/Kota (Level-2)
m5_level2 <- glmmTMB(
  online_learning ~ age_z + female + school_tier + r105_urban + tahun_f +
    exp_quint_f + krt_edu_cat + has_pip +
    device_tier + internet_at_home + internet_at_school +
    exp_quint_f:tahun_f + kab_internet_cov_z +
    (1 | kode_bps),
  data = df_a, family = binomial("logit"), weights = weind_norm_kab, control = ctrl
)

# M6: Menguji Random Slope (variasi efek internet rumah antar-Kab/Kota)
m6_rslope <- glmmTMB(
  online_learning ~ age_z + female + school_tier + r105_urban + tahun_f +
    exp_quint_f + krt_edu_cat + has_pip +
    device_tier + internet_at_home + internet_at_school +
    exp_quint_f:tahun_f + kab_internet_cov_z +
    (1 + internet_at_home | kode_bps),
  data = df_a, family = binomial("logit"), weights = weind_norm_kab, control = ctrl
)

print(anova(m5_level2, m6_rslope))

# ------------------------------------------------------------------------------
# TAHAP 5: ANALISIS TRACK B (2022–2023: SEKTOR SEKOLAH NEGERI VS SWASTA)
# ------------------------------------------------------------------------------
m_track_b <- glmmTMB(
  online_learning ~ age_z + female + school_tier + school_sector +
    device_tier + internet_at_home + internet_at_school +
    exp_quint_f + krt_edu_cat + has_pip +
    r105_urban + tahun_f + school_sector:tahun_f +
    (1 | kode_bps),
  data = df_b,
  family = binomial("logit"),
  weights = weind_norm_kab,
  control = ctrl
)
summary(m_track_b)

# ------------------------------------------------------------------------------
# TAHAP 6: DIAGNOSTIK & UJI SENSITIVITAS
# ------------------------------------------------------------------------------
# A. Uji Sensitivitas: Weighted vs Unweighted (m4_inter)
m4_unweighted <- update(m4_inter, weights = NULL)

modelsummary(
  list(
    "M1: Demo"        = m1_demo,
    "M2: +SES"        = m2_ses,
    "M3: +ICT"        = m3_ict,
    "M4: Weighted"    = m4_inter,
    "M4: Unweighted"  = m4_unweighted
  ),
  exponentiate = TRUE,
  stars = TRUE,
  gof_map = c("nobs", "aic", "bic", "logLik")
)

# B. Cek Multikolinearitas (VIF)
print(performance::check_collinearity(m3_ict))

# C. Hitung Average Marginal Effects (AME)
ame_m4 <- avg_slopes(
  m4_inter,
  variables = c("device_tier", "internet_at_home", "internet_at_school", "r105_urban", "exp_quint_f"),
  wts = "weind_norm_kab"
)
print(ame_m4)

# D. Penurunan Varians Level-2 (PCV) dari M0 ke M4
var_m0 <- as.numeric(VarCorr(m0_null)$cond$kode_bps)
var_m4 <- as.numeric(VarCorr(m4_inter)$cond$kode_bps)
pcv    <- ((var_m0 - var_m4) / var_m0) * 100
cat(sprintf("Penurunan varians antar-Kab/Kota (PCV) dari M0 ke M4: %.2f%%\n", pcv))

# Cetak tabel perbandingan model ke console dalam format teks/markdown
modelsummary(
  list(
    "M1: Demo"        = m1_demo,
    "M2: +SES"        = m2_ses,
    "M3: +ICT"        = m3_ict,
    "M4: Weighted"    = m4_inter,
    "M4: Unweighted"  = m4_unweighted
  ),
  exponentiate = TRUE,
  stars = TRUE,
  output = "markdown"
)

summary(m6_rslope)

# Ekstrak varians & korelasi random intercept vs random slope antar-Kab/Kota
print(VarCorr(m6_rslope))