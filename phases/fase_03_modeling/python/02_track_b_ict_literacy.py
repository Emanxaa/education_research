"""
Phase 3 (Python Side-by-Side): Track B Multilevel Logistic Regression (2022-2023)
Outcomes: Y2 = ict_literacy (R812) and Y1 = online_learning (R811_H)
(N = 14,063 formal secondary students, including school_sector Negeri vs Swasta).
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


def run_track_b_for_outcome(df: pd.DataFrame, outcome: str) -> tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    specs = {
        "M0_Null": f"{outcome} ~ 1",
        "M1_Student_School": f"{outcome} ~ age_c + female + school_tier + school_sector + has_kip + has_pip",
        "M2_Device_SES": (
            f"{outcome} ~ age_c + female + school_tier + school_sector + has_kip + has_pip + "
            "device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c"
        ),
        "M3_Context_Wave": (
            f"{outcome} ~ age_c + female + school_tier + school_sector + has_kip + has_pip + "
            "device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + "
            "r105_urban + tipe_wilayah + y2023"
        ),
        "M4_Interactions": (
            f"{outcome} ~ age_c + female + school_tier + school_sector + has_kip + has_pip + "
            "device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + "
            "r105_urban + tipe_wilayah + y2023 + "
            "exp_quintile_c:y2023 + exp_quintile_c:r105_urban + has_computer_device:y2023"
        ),
    }

    coef_list, fit_list, ranef_list = [], [], []
    tau2_null = None
    for name, fml in specs.items():
        cdf, fmeta, rdf = fit_glmm_ri_ghq(df, fml, cluster_col="kode_bps", weight_col="weind_norm_kab")
        if tau2_null is None:
            tau2_null = fmeta["tau2"]
        pcv = ((tau2_null - fmeta["tau2"]) / tau2_null * 100.0) if tau2_null > 0 else 0.0
        cdf["outcome"] = outcome
        cdf["model"] = name
        cdf["estimator"] = "GLMM_AGHQ15_CarleA"
        fmeta["outcome"] = outcome
        fmeta["model"] = name
        fmeta["pcv_pct"] = round(pcv, 2)
        rdf["outcome"] = outcome
        rdf["model"] = name
        coef_list.append(cdf)
        fit_list.append(fmeta)
        ranef_list.append(rdf)

    for name in ("M3_Context_Wave", "M4_Interactions"):
        scdf, _ = fit_cluster_survey_glm(df, specs[name], weight_col="weind", cluster_col="psu_wi1")
        scdf["outcome"] = outcome
        scdf["model"] = f"{name}_SurveyGLM"
        scdf["estimator"] = "ClusterGLM_WEIND"
        coef_list.append(scdf)

    return pd.concat(coef_list, ignore_index=True), pd.DataFrame(fit_list), pd.concat(ranef_list, ignore_index=True)


def main() -> None:
    repo = find_repo_root(THIS_DIR)
    tables_dir = repo / "tables"
    tables_dir.mkdir(parents=True, exist_ok=True)

    df = prepare_analytic_data("B")
    c_ict, f_ict, r_ict = run_track_b_for_outcome(df, "ict_literacy")
    c_ol, f_ol, r_ol = run_track_b_for_outcome(df, "online_learning")

    df_coef = pd.concat([c_ict, c_ol], ignore_index=True)
    df_fit = pd.concat([f_ict, f_ol], ignore_index=True)
    df_ranef = pd.concat([r_ict, r_ol], ignore_index=True)

    df_coef.to_csv(tables_dir / "py_track_b_coef.csv", index=False)
    df_fit.to_csv(tables_dir / "py_track_b_fit.csv", index=False)
    df_ranef.to_csv(tables_dir / "py_track_b_ranef.csv", index=False)

    print("=== PYTHON TRACK B MODEL FIT SUMMARY ===")
    print(df_fit.to_string(index=False))


if __name__ == "__main__":
    main()
