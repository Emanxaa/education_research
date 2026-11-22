"""
Phase 4 (Python Side-by-Side): Model Diagnostics (VIF, Rank ROC-AUC, Brier, Tjur R2)
& Four Mandatory Sensitivity Checks on M3_Context_Wave.

Exports to `tables/`:
  - `py_diagnostics_vif_auc.csv`
  - `py_diagnostics_vif_terms.csv`
  - `py_sensitivity_summary.csv`
"""

from __future__ import annotations

import math
import sqlite3
import sys
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
import pandas as pd
import patsy
from scipy import special

THIS_DIR = Path(__file__).resolve().parent
PHASE3_PY = THIS_DIR.parents[1] / "fase_03_modeling" / "python"
if str(PHASE3_PY) not in sys.path:
    sys.path.insert(0, str(PHASE3_PY))

from modeling_utils import find_repo_root, fit_glmm_ri_ghq, prepare_analytic_data


TRACK_A_SPECS: Dict[str, str] = {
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


def get_track_b_specs(outcome: str) -> Dict[str, str]:
    return {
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


def mann_whitney_auc(y_true: np.ndarray, scores: np.ndarray) -> float:
    """Exact rank-sum ROC-AUC without external C/DLL dependencies."""
    y_bin = np.asarray(y_true, dtype=int)
    n1 = int(np.sum(y_bin == 1))
    n0 = int(np.sum(y_bin == 0))
    if n1 == 0 or n0 == 0:
        return float("nan")
    # Average ranks for ties via scipy.stats.rankdata equivalent using pandas
    ranks = pd.Series(scores).rank(method="average").to_numpy(dtype=float)
    rank_sum_1 = float(np.sum(ranks[y_bin == 1]))
    return (rank_sum_1 - n1 * (n1 + 1) / 2.0) / (n1 * n0)


def compute_vif_table(x_df: pd.DataFrame) -> Tuple[float, pd.DataFrame]:
    """Compute column-wise VIF via diagonal of inverse correlation matrix."""
    cols = [c for c in x_df.columns if c != "Intercept"]
    if len(cols) == 0:
        return float("nan"), pd.DataFrame(columns=["term", "vif"])
    if len(cols) == 1:
        return 1.0, pd.DataFrame({"term": cols, "vif": [1.0]})
    x_sub = x_df[cols].to_numpy(dtype=float)
    corr = np.corrcoef(x_sub, rowvar=False)
    vifs = np.diag(np.linalg.pinv(corr))
    vdf = pd.DataFrame({"term": cols, "vif": np.round(vifs, 4)})
    return float(np.max(vifs)), vdf


def evaluate_model_diagnostics(
    df: pd.DataFrame,
    track: str,
    outcome: str,
    specs: Dict[str, str],
    coef_df: pd.DataFrame,
    fit_df: pd.DataFrame,
    ranef_df: pd.DataFrame,
) -> Tuple[List[dict], List[dict]]:
    diag_rows: List[dict] = []
    vif_term_rows: List[dict] = []

    kode_str = df["kode_bps"].astype(str)
    w_norm = df["weind_norm_kab"].to_numpy(dtype=float)
    w_norm = w_norm / np.sum(w_norm)

    for model_name, fml in specs.items():
        ym, xm = patsy.dmatrices(fml, data=df, return_type="dataframe")
        y = ym.iloc[:, 0].to_numpy(dtype=float)

        c_sub = coef_df[coef_df["model"] == model_name]
        if "outcome" in c_sub.columns:
            c_sub = c_sub[c_sub["outcome"] == outcome]
        beta_map = dict(zip(c_sub["term"], c_sub["beta"]))
        beta_vec = np.array([beta_map[col] for col in xm.columns], dtype=float)

        r_sub = ranef_df[ranef_df["model"] == model_name]
        if "outcome" in r_sub.columns:
            r_sub = r_sub[r_sub["outcome"] == outcome]
        u_map = dict(zip(r_sub["kode_bps"].astype(str), r_sub["u_hat"]))
        u_vec = kode_str.map(u_map).to_numpy(dtype=float)

        eta_marg = xm.to_numpy(dtype=float) @ beta_vec
        eta_cond = eta_marg + u_vec
        p_marg = special.expit(eta_marg)
        p_cond = special.expit(eta_cond)

        auc_marg = mann_whitney_auc(y, p_marg)
        auc_cond = mann_whitney_auc(y, p_cond)
        tjur_r2 = float(np.mean(p_cond[y == 1]) - np.mean(p_cond[y == 0]))
        brier_w = float(np.sum(w_norm * ((y - p_cond) ** 2)))

        max_vif, vdf = compute_vif_table(xm)
        if model_name in ("M3_Context_Wave", "M4_Interactions"):
            vdf = vdf.copy()
            vdf["track"] = track
            vdf["outcome"] = outcome
            vdf["model"] = model_name
            vif_term_rows.extend(vdf.to_dict(orient="records"))

        f_sub = fit_df[fit_df["model"] == model_name]
        if "outcome" in f_sub.columns:
            f_sub = f_sub[f_sub["outcome"] == outcome]
        frow = f_sub.iloc[0]

        diag_rows.append(
            {
                "track": track,
                "outcome": outcome,
                "model": model_name,
                "n": int(frow["n"]),
                "tau2": float(frow["tau2"]),
                "icc": float(frow["icc"]),
                "mor": float(frow["mor"]),
                "pcv_pct": float(frow["pcv_pct"]),
                "aic": float(frow["aic"]),
                "bic": float(frow["bic"]),
                "max_vif": round(max_vif, 4) if not math.isnan(max_vif) else None,
                "auc_marginal": round(auc_marg, 5),
                "auc_conditional": round(auc_cond, 5),
                "tjur_r2_cond": round(tjur_r2, 5),
                "brier_weighted": round(brier_w, 5),
            }
        )

    return diag_rows, vif_term_rows


def prepare_all_secondary_data(track: str, repo: Path) -> pd.DataFrame:
    """Load ALL secondary students including non-formal (Paket B/C) & special schools."""
    sqlite_path = repo / "data" / "master_j2_t1_digital_learning.sqlite"
    where = "tahun >= 2020" if track.upper() == "A" else "tahun >= 2022"
    with sqlite3.connect(sqlite_path) as conn:
        df = pd.read_sql_query(f"SELECT * FROM fact_secondary_students WHERE {where}", conn)

    df = df.copy()
    df["age_c"] = df["age"] - 15.0
    df["hh_size_c"] = df["hh_size"] - 4.0
    df["exp_quintile_c"] = df["exp_quintile"] - 3.0
    df["y2021"] = (df["tahun"] == 2021).astype(int)
    df["y2022"] = (df["tahun"] == 2022).astype(int)
    df["y2023"] = (df["tahun"] == 2023).astype(int)
    df["school_tier"] = pd.Categorical(
        df["school_tier"], categories=["Junior_Secondary", "Senior_General", "Senior_Vocational"]
    )
    df["device_tier"] = pd.Categorical(
        df["device_tier"], categories=["HP_Only", "None", "PC_Laptop_Tablet"]
    )
    df["exp_quintile_f"] = pd.Categorical(df["exp_quintile"].astype(int), categories=[1, 2, 3, 4, 5])
    df["krt_edu_cat"] = pd.Categorical(
        df["krt_edu_cat"],
        categories=["Primary_SD", "No_Primary", "Junior_SMP", "Senior_SMA_SMK", "Tertiary_Univ"],
    )
    df["tipe_wilayah"] = pd.Categorical(df["tipe_wilayah"], categories=["KABUPATEN", "KOTA"])
    if track.upper() == "B":
        df["school_sector"] = pd.Categorical(df["school_sector"], categories=["Negeri", "Swasta"])
    return df.reset_index(drop=True)


def run_sensitivity_suite(
    repo: Path,
    coef_a: pd.DataFrame,
    fit_a: pd.DataFrame,
    coef_b: pd.DataFrame,
    fit_b: pd.DataFrame,
) -> pd.DataFrame:
    focal_terms = {
        "device_tier[T.PC_Laptop_Tablet]",
        "device_tier[T.None]",
        "internet_at_home",
        "exp_quintile_f[T.5]",
        "r105_urban",
        "school_tier[T.Senior_Vocational]",
        "school_sector[T.Swasta]",
        "internet_at_school",
    }

    rows: List[dict] = []

    def append_rows(track: str, outcome: str, spec_name: str, cdf: pd.DataFrame, fmeta: dict) -> None:
        sub = cdf[cdf["term"].isin(focal_terms)]
        for _, r in sub.iterrows():
            rows.append(
                {
                    "track": track,
                    "outcome": outcome,
                    "sensitivity": spec_name,
                    "term": r["term"],
                    "n": int(fmeta["n"]),
                    "tau2": float(fmeta["tau2"]),
                    "icc": float(fmeta["icc"]),
                    "mor": float(fmeta["mor"]),
                    "or": round(float(r["or"]), 4),
                    "ci_low": round(float(r["ci_low"]), 4),
                    "ci_high": round(float(r["ci_high"]), 4),
                    "p_value": round(float(r["p_value"]), 6),
                }
            )

    # 1. Baseline M3 from Phase 3
    fmeta_a0 = fit_a[fit_a["model"] == "M3_Context_Wave"].iloc[0].to_dict()
    append_rows("A", "online_learning", "S0_Baseline_M3", coef_a[coef_a["model"] == "M3_Context_Wave"], fmeta_a0)

    df_a = prepare_analytic_data("A")
    df_a["weind_trim_kab"] = df_a["weind_trim_p99"] / df_a.groupby(["tahun", "kode_bps"])["weind_trim_p99"].transform("mean")
    df_a_all = prepare_all_secondary_data("A", repo)

    base_a_fml = TRACK_A_SPECS["M3_Context_Wave"]
    sens_a_specs = [
        ("S1_Trimmed_P99", df_a, base_a_fml, "weind_trim_kab"),
        ("S2_Typical_Age_11_19", df_a[df_a["is_typical_age_11_19"] == 1].reset_index(drop=True), base_a_fml, "weind_norm_kab"),
        ("S3_All_Secondary_Incl_NonFormal", df_a_all, base_a_fml, "weind_norm_kab"),
        ("S4_Add_Internet_At_School", df_a, base_a_fml + " + internet_at_school", "weind_norm_kab"),
    ]
    for sname, sdf, sfml, wcol in sens_a_specs:
        cdf, fmeta, _ = fit_glmm_ri_ghq(sdf, sfml, cluster_col="kode_bps", weight_col=wcol)
        append_rows("A", "online_learning", sname, cdf, fmeta)

    # 2. Track B baseline + 4 sensitivity specs on both outcomes
    df_b = prepare_analytic_data("B")
    df_b["weind_trim_kab"] = df_b["weind_trim_p99"] / df_b.groupby(["tahun", "kode_bps"])["weind_trim_p99"].transform("mean")
    df_b_all = prepare_all_secondary_data("B", repo)

    for outcome in ("ict_literacy", "online_learning"):
        fmeta_b0 = fit_b[(fit_b["outcome"] == outcome) & (fit_b["model"] == "M3_Context_Wave")].iloc[0].to_dict()
        append_rows(
            "B",
            outcome,
            "S0_Baseline_M3",
            coef_b[(coef_b["outcome"] == outcome) & (coef_b["model"] == "M3_Context_Wave")],
            fmeta_b0,
        )
        base_b_fml = get_track_b_specs(outcome)["M3_Context_Wave"]
        sens_b_specs = [
            ("S1_Trimmed_P99", df_b, base_b_fml, "weind_trim_kab"),
            ("S2_Typical_Age_11_19", df_b[df_b["is_typical_age_11_19"] == 1].reset_index(drop=True), base_b_fml, "weind_norm_kab"),
            ("S3_All_Secondary_Incl_NonFormal", df_b_all, base_b_fml, "weind_norm_kab"),
            ("S4_Add_Internet_At_School", df_b, base_b_fml + " + internet_at_school", "weind_norm_kab"),
        ]
        for sname, sdf, sfml, wcol in sens_b_specs:
            cdf, fmeta, _ = fit_glmm_ri_ghq(sdf, sfml, cluster_col="kode_bps", weight_col=wcol)
            append_rows("B", outcome, sname, cdf, fmeta)

    return pd.DataFrame(rows)


def main() -> None:
    repo = find_repo_root(THIS_DIR)
    tables_dir = repo / "tables"

    coef_a = pd.read_csv(tables_dir / "py_track_a_coef.csv")
    fit_a = pd.read_csv(tables_dir / "py_track_a_fit.csv")
    ranef_a = pd.read_csv(tables_dir / "py_track_a_ranef.csv")

    coef_b = pd.read_csv(tables_dir / "py_track_b_coef.csv")
    fit_b = pd.read_csv(tables_dir / "py_track_b_fit.csv")
    ranef_b = pd.read_csv(tables_dir / "py_track_b_ranef.csv")

    df_a = prepare_analytic_data("A")
    df_b = prepare_analytic_data("B")

    d_a, vt_a = evaluate_model_diagnostics(df_a, "A", "online_learning", TRACK_A_SPECS, coef_a, fit_a, ranef_a)
    d_b1, vt_b1 = evaluate_model_diagnostics(
        df_b, "B", "ict_literacy", get_track_b_specs("ict_literacy"), coef_b, fit_b, ranef_b
    )
    d_b2, vt_b2 = evaluate_model_diagnostics(
        df_b, "B", "online_learning", get_track_b_specs("online_learning"), coef_b, fit_b, ranef_b
    )

    df_diag = pd.DataFrame(d_a + d_b1 + d_b2)
    df_vif_terms = pd.DataFrame(vt_a + vt_b1 + vt_b2)
    df_sens = run_sensitivity_suite(repo, coef_a, fit_a, coef_b, fit_b)

    df_diag.to_csv(tables_dir / "py_diagnostics_vif_auc.csv", index=False)
    df_vif_terms.to_csv(tables_dir / "py_diagnostics_vif_terms.csv", index=False)
    df_sens.to_csv(tables_dir / "py_sensitivity_summary.csv", index=False)

    print("=== PYTHON PHASE 4 DIAGNOSTICS (VIF < 5, ROC-AUC, BRIER, TJUR R2) ===")
    print(df_diag[["track", "outcome", "model", "max_vif", "auc_marginal", "auc_conditional", "tjur_r2_cond", "brier_weighted"]].to_string(index=False))
    print("\n=== PYTHON PHASE 4 SENSITIVITY SUMMARY (S0-S4, SAMPLE ROWS) ===")
    print(df_sens[df_sens["term"] == "device_tier[T.PC_Laptop_Tablet]"].to_string(index=False))


if __name__ == "__main__":
    main()
