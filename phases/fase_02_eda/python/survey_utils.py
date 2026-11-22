"""
Complex-survey EDA utilities for J2-T1 (SUSENAS West Java 2020-2023).
Provides exact Taylor-linearized domain proportions, means, and two-group Wald
tests matching R `survey::svydesign(..., nest = TRUE)` with `lonely.psu = "adjust"`.
"""

from __future__ import annotations

import math
import sqlite3
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Tuple

import numpy as np
import pandas as pd
from scipy import stats


def get_repo_root() -> Path:
    """Resolve repository root cleanly regardless of package nesting depth."""
    cur = Path(__file__).resolve().parent
    for candidate in [cur, *cur.parents]:
        if (candidate / "config" / "master_wilayah.json").exists() and (candidate / "data").exists():
            return candidate
    return cur.parents[2]


def load_tables(sqlite_path: Optional[Path] = None) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Load students, household context, and Kab/Kota summary tables read-only."""
    if sqlite_path is None:
        sqlite_path = get_repo_root() / "data" / "master_j2_t1_digital_learning.sqlite"
    with sqlite3.connect(sqlite_path) as conn:
        df_stu = pd.read_sql_query("SELECT * FROM fact_secondary_students", conn)
        df_hh = pd.read_sql_query("SELECT * FROM fact_household_context", conn)
        df_agg = pd.read_sql_query("SELECT * FROM agg_kabkota_wave_summary", conn)
    return df_stu, df_hh, df_agg


def _ultimate_cluster_var(
    df_design: pd.DataFrame,
    e: np.ndarray,
    strata_col: str,
    psu_col: str,
) -> float:
    """Compute stratified ultimate-cluster Taylor variance with lonely-PSU adjustment."""
    psu_totals = (
        pd.DataFrame(
            {
                "strata": df_design[strata_col].to_numpy(),
                "psu": df_design[psu_col].to_numpy(),
                "e": e,
            }
        )
        .groupby(["strata", "psu"], sort=False)["e"]
        .sum()
        .reset_index()
    )
    global_mean = float(psu_totals["e"].mean())
    var_hat = 0.0
    for _, grp in psu_totals.groupby("strata", sort=False):
        vals = grp["e"].to_numpy()
        m_h = len(vals)
        if m_h > 1:
            s2 = float(np.sum((vals - vals.mean()) ** 2) / (m_h - 1))
            var_hat += m_h * s2
        else:
            var_hat += float((vals[0] - global_mean) ** 2)
    return max(0.0, var_hat)


def svy_mean_ci(
    df_design: pd.DataFrame,
    value_col: str,
    domain_mask: Optional[np.ndarray] = None,
    weight_col: str = "weind",
    strata_col: str = "strata_code",
    psu_col: str = "psu_wi1",
    scale: float = 1.0,
) -> Dict[str, float]:
    """
    Estimate complex-survey weighted mean/proportion and Taylor-linearized 95% CI.
    Pass `scale=100.0` to express binary outcomes in percentage points (%).
    """
    if domain_mask is None:
        domain_mask = np.ones(len(df_design), dtype=bool)
    else:
        domain_mask = np.asarray(domain_mask, dtype=bool)

    valid = df_design[value_col].notna().to_numpy() & domain_mask
    n_sub = int(valid.sum())
    if n_sub == 0:
        return {
            "n": 0,
            "pop": 0.0,
            "n_eff": 0.0,
            "est": float("nan"),
            "se": float("nan"),
            "ci_low": float("nan"),
            "ci_high": float("nan"),
        }

    w_all = df_design[weight_col].to_numpy(dtype=float)
    y_all = df_design[value_col].fillna(0.0).to_numpy(dtype=float)
    w_sub = w_all[valid]
    y_sub = y_all[valid]
    w_sum = float(np.sum(w_sub))
    n_eff = float((w_sum ** 2) / np.sum(w_sub ** 2))
    mu_hat = float(np.sum(w_sub * y_sub) / w_sum)

    e = (valid.astype(float) * w_all * (y_all - mu_hat)) / w_sum
    se = math.sqrt(_ultimate_cluster_var(df_design, e, strata_col=strata_col, psu_col=psu_col))

    lo = mu_hat - 1.96 * se
    hi = mu_hat + 1.96 * se
    if scale == 100.0:
        lo = max(0.0, lo)
        hi = min(1.0, hi)
    return {
        "n": n_sub,
        "pop": w_sum,
        "n_eff": n_eff,
        "est": mu_hat * scale,
        "se": se * scale,
        "ci_low": lo * scale,
        "ci_high": hi * scale,
    }


def svy_subgroup_grid(
    df_formal: pd.DataFrame,
    outcome_col: str,
    group_cols: Iterable[str],
    wave_col: str = "tahun",
    weight_col: str = "weind",
) -> pd.DataFrame:
    """Compute survey-weighted percentages and 95% CIs per wave x subgroup levels."""
    group_cols = list(group_cols)
    rows: List[dict] = []
    for yr, df_yr in df_formal.groupby(wave_col, sort=True):
        df_yr = df_yr.reset_index(drop=True)
        if df_yr[outcome_col].isna().all():
            continue
        combos = df_yr[group_cols].drop_duplicates().sort_values(group_cols)
        for _, key_row in combos.iterrows():
            mask = np.ones(len(df_yr), dtype=bool)
            rec = {wave_col: int(yr)}
            for gc in group_cols:
                val = key_row[gc]
                rec[gc] = val
                mask &= (df_yr[gc] == val).to_numpy()
            stats_dict = svy_mean_ci(df_yr, outcome_col, domain_mask=mask, weight_col=weight_col, scale=100.0)
            rec.update(
                {
                    "n": stats_dict["n"],
                    "n_eff": round(stats_dict["n_eff"], 1),
                    "pct": round(stats_dict["est"], 2),
                    "se_pct": round(stats_dict["se"], 3),
                    "ci_low": round(stats_dict["ci_low"], 2),
                    "ci_high": round(stats_dict["ci_high"], 2),
                }
            )
            rows.append(rec)
    return pd.DataFrame(rows)


def svy_diff_wald_test(
    df_wave: pd.DataFrame,
    outcome_col: str,
    mask_high: np.ndarray,
    mask_low: np.ndarray,
    weight_col: str = "weind",
    strata_col: str = "strata_code",
    psu_col: str = "psu_wi1",
) -> Dict[str, float]:
    """
    Design-based Wald test for difference (est_high - est_low) in percentage points
    using covariance of Taylor-linearized domain residuals across PSUs.
    """
    mask_high = np.asarray(mask_high, dtype=bool) & df_wave[outcome_col].notna().to_numpy()
    mask_low = np.asarray(mask_low, dtype=bool) & df_wave[outcome_col].notna().to_numpy()
    w = df_wave[weight_col].to_numpy(dtype=float)
    y = df_wave[outcome_col].fillna(0.0).to_numpy(dtype=float)

    w1 = float(np.sum(w[mask_high]))
    w0 = float(np.sum(w[mask_low]))
    p1 = float(np.sum(w[mask_high] * y[mask_high]) / w1)
    p0 = float(np.sum(w[mask_low] * y[mask_low]) / w0)

    e_diff = (mask_high.astype(float) * w * (y - p1)) / w1 - (mask_low.astype(float) * w * (y - p0)) / w0
    se_diff = math.sqrt(_ultimate_cluster_var(df_wave, e_diff, strata_col=strata_col, psu_col=psu_col))
    diff_pp = (p1 - p0) * 100.0
    se_pp = se_diff * 100.0
    z_val = diff_pp / se_pp if se_pp > 0 else float("nan")
    p_val = float(2.0 * (1.0 - stats.norm.cdf(abs(z_val)))) if not math.isnan(z_val) else float("nan")
    return {
        "pct_high": round(p1 * 100.0, 2),
        "pct_low": round(p0 * 100.0, 2),
        "diff_pp": round(diff_pp, 2),
        "se_diff_pp": round(se_pp, 3),
        "ci_low_pp": round(diff_pp - 1.96 * se_pp, 2),
        "ci_high_pp": round(diff_pp + 1.96 * se_pp, 2),
        "z_stat": round(z_val, 3),
        "p_value": p_val,
    }
