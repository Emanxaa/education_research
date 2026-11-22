"""
Phase 3 (Python Side-by-Side): Track A Multilevel Logistic Regression (2020-2023)
Outcome Y1 = online_learning (N = 28,556 formal secondary students in 27 Kab/Kota).
Fits sequential M0 (Null) -> M4 (+ Cross-Level Interactions) with Carle (2009)
scaled weights (`weind_norm_kab`) + PSU cluster-robust survey GLM benchmark.
"""

from __future__ import annotations

import sys
from pathlib import Path
import pandas as pd

THIS_DIR = Path(__file__).resolve().parent
if str(THIS_DIR) not in sys.path:
    sys.path.insert(0, str(THIS_DIR))

from modeling_utils import (
    find_repo_root,
    fit_cluster_survey_glm,
    fit_glmm_ri_ghq,
    prepare_analytic_data,
)


def main() -> None:
    repo = find_repo_root(THIS_DIR)
    tables_dir = repo / "tables"
    tables_dir.mkdir(parents=True, exist_ok=True)

    df = prepare_analytic_data("A")
    specs = {
        "M0_Null": "online_learning ~ 1",
        "M1_Student_School": "online_learning ~ age_c + female + school_tier + has_kip + has_pip",
        "M2_Device_SES": (
            "online_learning ~ age_c + female + school_tier + has_kip + has_pip + "
            "device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c"
        ),
        "M3_Context_Wave": (
            "online_learning ~ age_c + female + school_tier + has_kip + has_pip + "
            "device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + "
            "r105_urban + tipe_wilayah + y2021 + y2022 + y2023"
        ),
        "M4_Interactions": (
            "online_learning ~ age_c + female + school_tier + has_kip + has_pip + "
            "device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + "
            "r105_urban + tipe_wilayah + y2021 + y2022 + y2023 + "
            "exp_quintile_c:y2021 + exp_quintile_c:y2022 + exp_quintile_c:y2023 + "
            "exp_quintile_c:r105_urban + "
            "has_computer_device:y2021 + has_computer_device:y2022 + has_computer_device:y2023"
        ),
    }

    coef_list, fit_list, ranef_list = [], [], []
    tau2_null = None

    for name, fml in specs.items():
        cdf, fmeta, rdf = fit_glmm_ri_ghq(df, fml, cluster_col="kode_bps", weight_col="weind_norm_kab")
        if tau2_null is None:
            tau2_null = fmeta["tau2"]
        pcv = ((tau2_null - fmeta["tau2"]) / tau2_null * 100.0) if tau2_null > 0 else 0.0
        cdf["model"] = name
        cdf["estimator"] = "GLMM_AGHQ15_CarleA"
        fmeta["model"] = name
        fmeta["pcv_pct"] = round(pcv, 2)
        rdf["model"] = name
        coef_list.append(cdf)
        fit_list.append(fmeta)
        ranef_list.append(rdf)

    # Complex-survey cluster-robust GLM benchmark on M3 & M4
    for name in ("M3_Context_Wave", "M4_Interactions"):
        scdf, _ = fit_cluster_survey_glm(df, specs[name], weight_col="weind", cluster_col="psu_wi1")
        scdf["model"] = f"{name}_SurveyGLM"
        scdf["estimator"] = "ClusterGLM_WEIND"
        coef_list.append(scdf)

    df_coef = pd.concat(coef_list, ignore_index=True)
    df_fit = pd.DataFrame(fit_list)
    df_ranef = pd.concat(ranef_list, ignore_index=True)

    df_coef.to_csv(tables_dir / "py_track_a_coef.csv", index=False)
    df_fit.to_csv(tables_dir / "py_track_a_fit.csv", index=False)
    df_ranef.to_csv(tables_dir / "py_track_a_ranef.csv", index=False)

    print("=== PYTHON TRACK A MODEL FIT SUMMARY ===")
    print(df_fit.to_string(index=False))


if __name__ == "__main__":
    main()
