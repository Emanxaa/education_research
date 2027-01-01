"""
Phase 4 Extension (Python Side-by-Side):
  1. Track B Counterfactual G-Computation Predicted Probabilities & AME (delta-method SE)
     for BOTH `ict_literacy` (Structured ICT Learning Participation, R812) and
     `online_learning` (R811_H) across device_tier, internet_at_home, exp_quintile_f,
     school_tier, school_sector, and device_tier x wave.
  2. Pure Matrix Algebra Global Moran's I (zero blocked DLLs) across West Java's
     27 Kabupaten/Kota using verified Queen contiguity (`config/jabar_queen_adjacency.json`),
     with analytical randomization z-score and 9,999 Monte Carlo permutations (seed=42).
"""

from __future__ import annotations

import json
import math
import sys
from collections import deque
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
import pandas as pd
import patsy
from scipy import stats
from statsmodels.genmod import families
from statsmodels.genmod.generalized_linear_model import GLM

REPO = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(REPO / "phases" / "fase_03_modeling" / "python"))
from modeling_utils import prepare_analytic_data  # type: ignore


def build_and_validate_queen_W(adj_path: Path, expected_codes: List[str]) -> np.ndarray:
    raw = json.loads(adj_path.read_text(encoding="utf-8"))
    adj = raw["adjacency"]
    assert set(adj.keys()) == set(expected_codes), "Adjacency keys mismatch master_wilayah!"
    n = len(expected_codes)
    idx = {c: i for i, c in enumerate(expected_codes)}
    A = np.zeros((n, n), dtype=float)
    for u, nbrs in adj.items():
        for v in nbrs:
            assert u != v, f"Self-loop detected at {u}"
            A[idx[u], idx[v]] = 1.0
    assert np.array_equal(A, A.T), "Adjacency matrix is NOT symmetric!"
    row_sums = A.sum(axis=1)
    assert np.all(row_sums >= 1), "Isolated node detected in Queen adjacency!"
    # Connectedness check via BFS
    seen = {0}
    q = deque([0])
    while q:
        cur = q.popleft()
        for nxt in range(n):
            if A[cur, nxt] > 0 and nxt not in seen:
                seen.add(nxt)
                q.append(nxt)
    assert len(seen) == n, f"Graph disconnected: visited {len(seen)}/{n}"
    W = A / row_sums[:, None]
    return W


def global_moran_i(x: np.ndarray, W: np.ndarray, n_perm: int = 9999, seed: int = 42) -> Dict[str, float]:
    n = len(x)
    z = x - np.mean(x)
    m2 = float(np.sum(z * z))
    S0 = float(np.sum(W))
    I_obs = (n / S0) * float(z @ W @ z) / m2
    E_I = -1.0 / (n - 1.0)

    # Randomization variance (Cliff & Ord)
    S1 = 0.5 * float(np.sum((W + W.T) ** 2))
    S2 = float(np.sum((W.sum(axis=1) + W.sum(axis=0)) ** 2))
    b2 = (float(np.sum(z ** 4)) / n) / ((m2 / n) ** 2)
    A_term = n * ((n * n - 3 * n + 3) * S1 - n * S2 + 3 * S0 * S0)
    B_term = b2 * ((n * n - n) * S1 - 2 * n * S2 + 6 * S0 * S0)
    C_term = (n - 1) * (n - 2) * (n - 3) * S0 * S0
    var_I = (A_term - B_term) / C_term - E_I * E_I
    sd_I = math.sqrt(max(var_I, 1e-18))
    z_norm = (I_obs - E_I) / sd_I
    p_norm = float(2.0 * (1.0 - stats.norm.cdf(abs(z_norm))))

    rng = np.random.default_rng(seed)
    count_ext = 0
    obs_abs = abs(I_obs - E_I)
    for _ in range(n_perm):
        zp = rng.permutation(z)
        Ip = (n / S0) * float(zp @ W @ zp) / m2
        if abs(Ip - E_I) >= obs_abs - 1e-15:
            count_ext += 1
    p_perm = (count_ext + 1.0) / (n_perm + 1.0)
    return {
        "n_units": n,
        "moran_i": I_obs,
        "expected_i": E_I,
        "var_rand": var_I,
        "z_norm": z_norm,
        "p_norm_2s": p_norm,
        "p_perm_2s": p_perm,
        "n_perm": n_perm,
        "seed": seed,
    }


def fit_psu_glm_cov(df: pd.DataFrame, formula: str) -> Tuple[np.ndarray, np.ndarray, patsy.DesignInfo]:
    y_mat, x_mat = patsy.dmatrices(formula, data=df, return_type="dataframe")
    y = y_mat.iloc[:, 0].to_numpy(dtype=float)
    X = x_mat.to_numpy(dtype=float)
    w = df["weind"].to_numpy(dtype=float)
    w_s = w / np.mean(w)
    res = GLM(y, X, family=families.Binomial(), freq_weights=w_s).fit()
    beta = res.params.astype(float)
    p = 1.0 / (1.0 + np.exp(-np.clip(X @ beta, -30, 30)))
    bread = np.linalg.inv((X * (w_s * p * (1.0 - p))[:, None]).T @ X)
    scores = X * (w_s * (y - p))[:, None]
    cl_df = pd.DataFrame(scores)
    cl_df["_psu"] = df["psu_wi1"].to_numpy()
    S_c = cl_df.groupby("_psu", sort=False).sum().to_numpy(dtype=float)
    M = S_c.shape[0]
    meat = (M / (M - 1.0)) * (S_c.T @ S_c)
    V = bread @ meat @ bread
    return beta, V, x_mat.design_info


def gcomp_margin(
    df: pd.DataFrame,
    design_info: patsy.DesignInfo,
    beta: np.ndarray,
    V: np.ndarray,
    set_dict: Dict[str, object],
    w_arr: np.ndarray,
) -> Tuple[float, np.ndarray]:
    cf = df.copy()
    for k, v in set_dict.items():
        if isinstance(df[k].dtype, pd.CategoricalDtype):
            cf[k] = pd.Categorical([v] * len(cf), categories=df[k].cat.categories)
        else:
            cf[k] = v
    Xc = patsy.build_design_matrices([design_info], cf, return_type="dataframe")[0].to_numpy(dtype=float)
    p = 1.0 / (1.0 + np.exp(-np.clip(Xc @ beta, -30, 30)))
    w_norm = w_arr / np.sum(w_arr)
    pr = float(np.sum(w_norm * p))
    grad = np.sum((w_norm * p * (1.0 - p))[:, None] * Xc, axis=0)
    return pr, grad


def main() -> int:
    tables_dir = REPO / "tables"
    df_b = prepare_analytic_data(track="B")
    w_all = df_b["weind"].to_numpy(dtype=float)

    # ---- A. Track B G-Computation Margins & AME ----
    margin_rows = []
    for outcome in ("ict_literacy", "online_learning"):
        fml = (
            f"{outcome} ~ age_c + female + school_tier + school_sector + "
            "has_kip + has_pip + device_tier + internet_at_home + exp_quintile_f + "
            "krt_edu_cat + krt_female + hh_size_c + r105_urban + tipe_wilayah + y2023"
        )
        beta, V, dinfo = fit_psu_glm_cov(df_b, fml)

        def add_level(group: str, level_label: str, set_d: Dict[str, object]):
            pr, grad = gcomp_margin(df_b, dinfo, beta, V, set_d, w_all)
            se = float(math.sqrt(max(float(grad @ V @ grad), 0.0)))
            margin_rows.append({
                "outcome": outcome,
                "metric_type": "predicted_prob",
                "factor": group,
                "level": level_label,
                "est_pct": round(pr * 100.0, 4),
                "se_pct": round(se * 100.0, 4),
                "ci_low": round((pr - 1.96 * se) * 100.0, 4),
                "ci_high": round((pr + 1.96 * se) * 100.0, 4),
            })
            return pr, grad

        def add_ame(group: str, contrast_label: str, pr1: float, g1: np.ndarray, pr0: float, g0: np.ndarray):
            diff = pr1 - pr0
            gd = g1 - g0
            se = float(math.sqrt(max(float(gd @ V @ gd), 0.0)))
            margin_rows.append({
                "outcome": outcome,
                "metric_type": "ame_pp",
                "factor": group,
                "level": contrast_label,
                "est_pct": round(diff * 100.0, 4),
                "se_pct": round(se * 100.0, 4),
                "ci_low": round((diff - 1.96 * se) * 100.0, 4),
                "ci_high": round((diff + 1.96 * se) * 100.0, 4),
            })

        # 1. device_tier
        p_hp, g_hp = add_level("device_tier", "HP_Only", {"device_tier": "HP_Only"})
        p_pc, g_pc = add_level("device_tier", "PC_Laptop_Tablet", {"device_tier": "PC_Laptop_Tablet"})
        p_no, g_no = add_level("device_tier", "None", {"device_tier": "None"})
        add_ame("device_tier", "PC_Laptop_Tablet - HP_Only", p_pc, g_pc, p_hp, g_hp)
        add_ame("device_tier", "None - HP_Only", p_no, g_no, p_hp, g_hp)

        # 2. internet_at_home
        p_i0, g_i0 = add_level("internet_at_home", "No (0)", {"internet_at_home": 0})
        p_i1, g_i1 = add_level("internet_at_home", "Yes (1)", {"internet_at_home": 1})
        add_ame("internet_at_home", "Yes - No", p_i1, g_i1, p_i0, g_i0)

        # 3. exp_quintile_f
        q_res = {}
        for q in (1, 2, 3, 4, 5):
            q_res[q] = add_level("exp_quintile_f", f"Q{q}", {"exp_quintile_f": q})
        add_ame("exp_quintile_f", "Q5 - Q1", q_res[5][0], q_res[5][1], q_res[1][0], q_res[1][1])

        # 4. school_tier
        t_j, gj = add_level("school_tier", "Junior_Secondary", {"school_tier": "Junior_Secondary"})
        t_g, gg = add_level("school_tier", "Senior_General", {"school_tier": "Senior_General"})
        t_v, gv = add_level("school_tier", "Senior_Vocational", {"school_tier": "Senior_Vocational"})
        add_ame("school_tier", "Senior_General - Junior_Secondary", t_g, gg, t_j, gj)
        add_ame("school_tier", "Senior_Vocational - Junior_Secondary", t_v, gv, t_j, gj)

        # 5. school_sector
        s_n, gn = add_level("school_sector", "Negeri", {"school_sector": "Negeri"})
        s_s, gs = add_level("school_sector", "Swasta", {"school_sector": "Swasta"})
        add_ame("school_sector", "Swasta - Negeri", s_s, gs, s_n, gn)

        # 6. device_tier x wave
        for yr, yv in ((2022, 0), (2023, 1)):
            for dt in ("HP_Only", "PC_Laptop_Tablet", "None"):
                add_level("device_tier_x_wave", f"{dt}_{yr}", {"device_tier": dt, "y2023": yv})

    out_m = tables_dir / "py_predicted_margins_track_b.csv"
    pd.DataFrame(margin_rows).to_csv(out_m, index=False)
    print(f"Saved: {out_m} ({len(margin_rows)} rows)")

    # ---- B. Pure Matrix Algebra Global Moran's I ----
    wilayah = json.loads((REPO / "config" / "master_wilayah.json").read_text(encoding="utf-8"))
    codes = sorted([d["kode_bps"] for d in wilayah["kabupaten_kota_jabar"]])
    W = build_and_validate_queen_W(REPO / "config" / "jabar_queen_adjacency.json", codes)

    moran_rows = []
    # Python ranefs
    py_ra = pd.read_csv(tables_dir / "py_track_a_ranef.csv")
    py_rb = pd.read_csv(tables_dir / "py_track_b_ranef.csv")
    agg = pd.read_csv(REPO / "data" / "agg_kabkota_wave_summary.csv")
    agg["kode_bps"] = agg["kode_bps"].astype(str)

    targets = [
        ("Track_A_M3_online_learning_u_hat", py_ra[py_ra["model"] == "M3_Context_Wave"].assign(kode_bps=lambda d: d["kode_bps"].astype(str)).set_index("kode_bps").loc[codes, "u_hat"].to_numpy(dtype=float)),
        ("Track_B_M3_ict_literacy_u_hat", py_rb[(py_rb["model"] == "M3_Context_Wave") & (py_rb["outcome"] == "ict_literacy")].assign(kode_bps=lambda d: d["kode_bps"].astype(str)).set_index("kode_bps").loc[codes, "u_hat"].to_numpy(dtype=float)),
        ("Track_B_M3_online_learning_u_hat", py_rb[(py_rb["model"] == "M3_Context_Wave") & (py_rb["outcome"] == "online_learning")].assign(kode_bps=lambda d: d["kode_bps"].astype(str)).set_index("kode_bps").loc[codes, "u_hat"].to_numpy(dtype=float)),
        ("Raw_2023_structured_ict_pct", agg[agg["tahun"] == 2023].set_index("kode_bps").loc[codes, "weighted_ict_literacy_pct"].to_numpy(dtype=float)),
        ("Raw_2023_online_learning_pct", agg[agg["tahun"] == 2023].set_index("kode_bps").loc[codes, "weighted_online_learning_pct"].to_numpy(dtype=float)),
    ]
    for label, vec in targets:
        res = global_moran_i(vec, W, n_perm=9999, seed=42)
        res["target"] = label
        moran_rows.append(res)

    df_moran = pd.DataFrame(moran_rows)[["target", "n_units", "moran_i", "expected_i", "var_rand", "z_norm", "p_norm_2s", "p_perm_2s", "n_perm", "seed"]]
    out_sp = tables_dir / "py_spatial_moran_i.csv"
    df_moran.to_csv(out_sp, index=False)
    print(f"Saved: {out_sp}")
    print("\n=== PYTHON GLOBAL MORAN'S I (QUEEN CONTIGUITY, 27 KAB/KOTA) ===")
    print(df_moran.to_string(index=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
