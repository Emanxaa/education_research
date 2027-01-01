"""
Supplementary Mechanism Check (Track B 2022-2023): R811_K (Digital Content Creation)
Links R811_K from raw SUSENAS 2022-2023 KOR Individu PART1 losslessly onto
`fact_secondary_students` (`in_track_b_formal == 1`, N = 14,063) without modifying
the locked Phase 1 SQLite database or checksums.
"""

from __future__ import annotations

import os
import sys
from pathlib import Path

import numpy as np
import pandas as pd

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "phases" / "fase_02_eda" / "python"))
sys.path.insert(0, str(REPO / "phases" / "fase_03_modeling" / "python"))
from survey_utils import svy_mean_ci  # type: ignore
from modeling_utils import fit_cluster_survey_glm, prepare_analytic_data  # type: ignore


def load_susenas_root() -> Path:
    env_p = REPO / ".env"
    if env_p.exists():
        for line in env_p.read_text(encoding="utf-8-sig").splitlines():
            if line.strip().startswith("SUSENAS_ROOT="):
                return Path(line.split("=", 1)[1].strip().strip('"').strip("'"))
    return Path(os.environ.get("SUSENAS_ROOT", ""))


def load_r811k(susenas_root: Path) -> pd.DataFrame:
    frames = []
    for yr in (2022, 2023):
        p = susenas_root / str(yr) / "csv" / "KOR" / f"{yr} Maret JABAR - SUSENAS KOR INDIVIDU PART1.csv"
        raw = pd.read_csv(p, usecols=["URUT", "R401", "R808", "R811_K"], dtype=str, low_memory=False)
        raw["student_uid"] = f"{yr}_" + raw["URUT"].str.strip() + "_" + raw["R401"].str.strip()
        raw["digital_content_creation"] = (raw["R811_K"].fillna("").str.strip().str.upper() == "K").astype(int)
        frames.append(raw[["student_uid", "digital_content_creation"]])
    return pd.concat(frames, ignore_index=True)


def main() -> int:
    susenas_root = load_susenas_root()
    df = prepare_analytic_data(track="B")
    r811k = load_r811k(susenas_root)
    merged = df.merge(r811k, on="student_uid", how="left", validate="1:1")
    assert merged["digital_content_creation"].isna().sum() == 0, "Missing R811_K after merge!"
    assert len(merged) == 14063, f"Expected N=14063, got {len(merged)}"

    rows = []
    for yr in (2022, 2023):
        mask_y = (merged["tahun"] == yr).to_numpy()
        st = svy_mean_ci(merged, "digital_content_creation", domain_mask=mask_y, weight_col="weind", strata_col="strata_code", psu_col="psu_wi1", scale=100.0)
        rows.append({
            "section": "prevalence_wave",
            "tahun": str(yr),
            "group": "All_Formal_Secondary",
            "n": int(mask_y.sum()),
            "est_pct": round(st["est"], 2),
            "se_pct": round(st["se"], 2),
            "ci_low": round(st["ci_low"], 2),
            "ci_high": round(st["ci_high"], 2),
            "p_value": np.nan,
            "note": "Survey-weighted TSL prevalence of R811_K (Digital Content Creation)",
        })
        for dt in ("PC_Laptop_Tablet", "HP_Only", "None"):
            mask_d = ((merged["tahun"] == yr) & (merged["device_tier"] == dt)).to_numpy()
            if mask_d.sum() == 0:
                continue
            sd = svy_mean_ci(merged, "digital_content_creation", domain_mask=mask_d, weight_col="weind", strata_col="strata_code", psu_col="psu_wi1", scale=100.0)
            rows.append({
                "section": "prevalence_wave_device",
                "tahun": str(yr),
                "group": dt,
                "n": int(mask_d.sum()),
                "est_pct": round(sd["est"], 2),
                "se_pct": round(sd["se"], 2),
                "ci_low": round(sd["ci_low"], 2),
                "ci_high": round(sd["ci_high"], 2),
                "p_value": np.nan,
                "note": "Survey-weighted TSL prevalence of R811_K by device_tier",
            })

    formula = (
        "digital_content_creation ~ age_c + female + school_tier + school_sector + "
        "has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + "
        "krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2023"
    )
    coef_df, _ = fit_cluster_survey_glm(merged, formula, weight_col="weind", cluster_col="psu_wi1")
    for _, r in coef_df.iterrows():
        rows.append({
            "section": "m3_clusterglm_or",
            "tahun": "2022-2023",
            "group": r["term"],
            "n": len(merged),
            "est_pct": round(float(r["or"]), 6),
            "se_pct": round(float(r["se"]), 6),
            "ci_low": round(float(r["ci_low"]), 6),
            "ci_high": round(float(r["ci_high"]), 6),
            "p_value": float(r["p_value"]),
            "note": f"beta={r['beta']:.6f}; ClusterGLM M3 OR (est_pct=OR, se_pct=SE_beta)",
        })

    out = REPO / "tables" / "py_supplementary_r811k_content_creation.csv"
    pd.DataFrame(rows).to_csv(out, index=False)
    print(f"Saved: {out} (N={len(merged)}, rows={len(rows)})")
    sub_disp = pd.DataFrame(rows)
    print("\n--- Prevalence ---")
    print(sub_disp[sub_disp["section"].isin(["prevalence_wave", "prevalence_wave_device"])][["tahun", "group", "n", "est_pct", "se_pct", "ci_low", "ci_high"]].to_string(index=False))
    key_terms = ["PC_Laptop_Tablet", "None", "internet_at_home", "y2023", "Senior_Vocational", "Swasta"]
    print("\n--- Key M3 ORs (R811_K Digital Content Creation) ---")
    print(sub_disp[(sub_disp["section"] == "m3_clusterglm_or") & (sub_disp["group"].str.contains("|".join(key_terms), regex=True))][["group", "est_pct", "ci_low", "ci_high", "p_value"]].to_string(index=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
