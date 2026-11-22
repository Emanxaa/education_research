"""
Phase 3 (Python Side-by-Side): Survey-Weighted Multilevel Logistic Regression Utilities.
Provides:
  1. Consistent data preparation & full-rank reference-category encoding matching R.
  2. Weighted PSU-clustered sandwich Logistic GLM (`statsmodels.genmod.GLM`).
  3. 2-Level Random-Intercept Logistic Regression via 21-point Gauss-Hermite
     Quadrature MLE (`scipy.special.roots_hermite` + `L-BFGS-B` on normalized NLL)
     with Carle (2009) Method A scaled weights (`weind_norm_kab`).
"""

from __future__ import annotations

import math
import sqlite3
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
import pandas as pd
import patsy
from scipy import optimize, special, stats
from statsmodels.genmod import families
from statsmodels.genmod.generalized_linear_model import GLM


def find_repo_root(start: Optional[Path] = None) -> Path:
    cur = (start or Path(__file__).resolve()).resolve()
    if cur.is_file():
        cur = cur.parent
    for cand in [cur, *cur.parents]:
        if (cand / "config" / "master_wilayah.json").exists() and (cand / "data").exists():
            return cand
    return cur.parents[3]


def prepare_analytic_data(track: str = "A", sqlite_path: Optional[Path] = None) -> pd.DataFrame:
    """Load formal students for Track A (2020-2023) or Track B (2022-2023) with aligned factor refs."""
    if sqlite_path is None:
        sqlite_path = find_repo_root() / "data" / "master_j2_t1_digital_learning.sqlite"
    flag_col = "in_track_a_formal" if track.upper() == "A" else "in_track_b_formal"
    with sqlite3.connect(sqlite_path) as conn:
        df = pd.read_sql_query(f"SELECT * FROM fact_secondary_students WHERE {flag_col} = 1", conn)

    df = df.copy()
    df["age_c"] = df["age"] - 15.0
    df["hh_size_c"] = df["hh_size"] - 4.0
    df["exp_quintile_c"] = df["exp_quintile"] - 3.0

    # Explicit wave indicators ensure 100% identical full-rank interactions across patsy and R
    df["y2021"] = (df["tahun"] == 2021).astype(int)
    df["y2022"] = (df["tahun"] == 2022).astype(int)
    df["y2023"] = (df["tahun"] == 2023).astype(int)

    df["school_tier"] = pd.Categorical(
        df["school_tier"],
        categories=["Junior_Secondary", "Senior_General", "Senior_Vocational"],
    )
    df["device_tier"] = pd.Categorical(
        df["device_tier"],
        categories=["HP_Only", "None", "PC_Laptop_Tablet"],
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


def fit_cluster_survey_glm(
    df: pd.DataFrame,
    formula: str,
    weight_col: str = "weind",
    cluster_col: str = "psu_wi1",
) -> Tuple[pd.DataFrame, dict]:
    """
    Fit survey-weighted Logistic GLM with PSU-clustered Huber-White sandwich covariance:
        V_PSU = Bread * [M/(M-1) * sum_c (S_c S_c^T)] * Bread
    where S_c = sum_{i in c} w_i (y_i - p_hat_i) x_i.
    """
    y_mat, x_mat = patsy.dmatrices(formula, data=df, return_type="dataframe")
    y = y_mat.iloc[:, 0].to_numpy(dtype=float)
    x = x_mat.to_numpy(dtype=float)
    w = df[weight_col].to_numpy(dtype=float)
    w_scaled = w / np.mean(w)

    res = GLM(y, x, family=families.Binomial(), freq_weights=w_scaled).fit()
    p_hat = res.mu
    wt_hess = w_scaled * p_hat * (1.0 - p_hat)
    bread = np.linalg.pinv((x.T * wt_hess) @ x)

    # Aggregate weighted score residuals by PSU cluster
    scores = x * (w_scaled * (y - p_hat))[:, None]
    cluster_codes, _ = pd.factorize(df[cluster_col], sort=False)
    m_clusters = int(cluster_codes.max() + 1)
    cluster_scores = np.zeros((m_clusters, x.shape[1]), dtype=float)
    np.add.at(cluster_scores, cluster_codes, scores)

    dof_adj = m_clusters / max(1, m_clusters - 1)
    meat = dof_adj * (cluster_scores.T @ cluster_scores)
    cov = bread @ meat @ bread

    beta = res.params
    se = np.sqrt(np.maximum(1e-16, np.diag(cov)))
    z_vals = beta / se
    p_vals = 2.0 * (1.0 - stats.norm.cdf(np.abs(z_vals)))

    coef_df = pd.DataFrame(
        {
            "term": list(x_mat.columns),
            "beta": beta,
            "se": se,
            "or": np.exp(beta),
            "ci_low": np.exp(beta - 1.96 * se),
            "ci_high": np.exp(beta + 1.96 * se),
            "z_stat": z_vals,
            "p_value": p_vals,
        }
    )
    fit_meta = {"n": int(len(df)), "n_psu": m_clusters, "ll": float(res.llf)}
    return coef_df, fit_meta


def fit_glmm_ri_ghq(
    df: pd.DataFrame,
    fixed_formula: str,
    cluster_col: str = "kode_bps",
    weight_col: str = "weind_norm_kab",
    n_quad: int = 15,
) -> Tuple[pd.DataFrame, dict, pd.DataFrame]:
    """
    Fit 2-level random-intercept logistic regression via Adaptive Gauss-Hermite
    Quadrature MLE (AGHQ, Pinheiro & Bates 1995) with cluster-scaled weights
    (Carle 2009 Method A):
        logit P(Y_ij = 1 | X_ij, u_j) = X_ij beta + u_j,  u_j ~ N(0, tau^2).
    Adapting quadrature grid points around each cluster's conditional posterior
    mode u_hat_j and curvature s_j prevents discrete grid-aliasing on large clusters.
    """
    y_mat, x_mat = patsy.dmatrices(fixed_formula, data=df, return_type="dataframe")
    y = y_mat.iloc[:, 0].to_numpy(dtype=float)
    x = x_mat.to_numpy(dtype=float)
    col_names = list(x_mat.columns)
    w = df[weight_col].to_numpy(dtype=float)
    n_obs = len(df)

    cluster_codes, cluster_labels = pd.factorize(df[cluster_col], sort=True)
    n_clusters = len(cluster_labels)
    cluster_idx: List[np.ndarray] = [np.where(cluster_codes == j)[0] for j in range(n_clusters)]

    glm_init = GLM(y, x, family=families.Binomial(), freq_weights=w).fit()
    beta0 = glm_init.params
    theta0 = np.concatenate([beta0, np.array([math.log(0.25)])])

    gh_nodes, gh_weights = special.roots_hermite(n_quad)
    log_gh_scale = np.log(gh_weights) + gh_nodes ** 2
    half_log_2pi = 0.5 * math.log(2.0 * math.pi)
    sqrt2 = math.sqrt(2.0)

    def raw_ll_and_grad(theta: np.ndarray) -> Tuple[float, np.ndarray]:
        beta = theta[:-1]
        log_tau = float(np.clip(theta[-1], -8.0, 2.5))
        tau = math.exp(log_tau)
        inv_tau2 = 1.0 / (tau * tau)
        xb = x @ beta

        total_ll = 0.0
        grad_beta = np.zeros_like(beta)
        grad_log_tau = 0.0

        for idx in cluster_idx:
            y_j = y[idx]
            w_j = w[idx]
            xb_j = xb[idx]
            x_j = x[idx]

            # Newton steps for cluster j posterior mode u_hat_j & width s_j
            u = 0.0
            for _ in range(7):
                p_mode = special.expit(xb_j + u)
                g_u = float(np.sum(w_j * (y_j - p_mode))) - u * inv_tau2
                h_u = float(np.sum(w_j * p_mode * (1.0 - p_mode))) + inv_tau2
                step = g_u / h_u
                u += step
                if abs(step) < 1e-8:
                    break
            p_mode = special.expit(xb_j + u)
            s_j = 1.0 / math.sqrt(float(np.sum(w_j * p_mode * (1.0 - p_mode))) + inv_tau2)

            u_q = u + sqrt2 * s_j * gh_nodes
            eta_jq = xb_j[:, None] + u_q[None, :]
            ll_data = (w_j[:, None] * (y_j[:, None] * eta_jq - np.logaddexp(0.0, eta_jq))).sum(axis=0)
            ll_prior = -0.5 * (u_q ** 2) * inv_tau2 - log_tau - half_log_2pi
            log_terms = ll_data + ll_prior + math.log(sqrt2 * s_j) + log_gh_scale

            max_ll = float(np.max(log_terms))
            exp_s = np.exp(log_terms - max_ll)
            sum_exp = float(np.sum(exp_s))
            total_ll += max_ll + math.log(sum_exp)

            post_q = exp_s / sum_exp
            resid_i = (w_j[:, None] * (y_j[:, None] - special.expit(eta_jq))) @ post_q
            grad_beta += x_j.T @ resid_i
            grad_log_tau += float(np.sum(((u_q ** 2) * inv_tau2 - 1.0) * post_q))

        return total_ll, np.concatenate([grad_beta, [grad_log_tau]])

    # Minimize NLL scaled by 1/N so L-BFGS-B gradient & ftol conditioning is tight
    def scaled_obj(theta: np.ndarray) -> Tuple[float, np.ndarray]:
        ll, g = raw_ll_and_grad(theta)
        return -ll / n_obs, -g / n_obs

    bounds = [(None, None)] * len(beta0) + [(-8.0, 2.5)]
    opt = optimize.minimize(
        scaled_obj,
        theta0,
        method="L-BFGS-B",
        jac=True,
        bounds=bounds,
        options={"ftol": 1e-13, "gtol": 1e-8, "maxiter": 600},
    )

    theta_hat = opt.x
    ll_hat, _ = raw_ll_and_grad(theta_hat)
    k_params = len(theta_hat)
    aic = 2.0 * k_params - 2.0 * ll_hat
    bic = k_params * math.log(n_obs) - 2.0 * ll_hat

    # Finite-difference Hessian of negative raw log-likelihood
    eps = 1e-5
    hess = np.zeros((k_params, k_params), dtype=float)
    for k in range(k_params):
        step = np.zeros(k_params)
        step[k] = eps
        _, g_plus = raw_ll_and_grad(theta_hat + step)
        _, g_minus = raw_ll_and_grad(theta_hat - step)
        hess[:, k] = -(g_plus - g_minus) / (2.0 * eps)
    hess = 0.5 * (hess + hess.T)
    cov = np.linalg.pinv(hess)
    se_all = np.sqrt(np.maximum(1e-16, np.diag(cov)))

    beta_hat = theta_hat[:-1]
    se_beta = se_all[:-1]
    z_beta = beta_hat / se_beta
    p_beta = 2.0 * (1.0 - stats.norm.cdf(np.abs(z_beta)))

    coef_df = pd.DataFrame(
        {
            "term": col_names,
            "beta": beta_hat,
            "se": se_beta,
            "or": np.exp(beta_hat),
            "ci_low": np.exp(beta_hat - 1.96 * se_beta),
            "ci_high": np.exp(beta_hat + 1.96 * se_beta),
            "z_stat": z_beta,
            "p_value": p_beta,
        }
    )

    tau_hat = math.exp(float(theta_hat[-1]))
    tau2 = tau_hat ** 2
    icc = tau2 / (tau2 + (math.pi ** 2) / 3.0)
    mor = math.exp(math.sqrt(2.0 * tau2) * stats.norm.ppf(0.75))

    # Empirical Bayes posterior modes & SEs for random intercepts
    xb_hat = x @ beta_hat
    ranef_rows = []
    for j, idx in enumerate(cluster_idx):
        y_j, w_j, xb_j = y[idx], w[idx], xb_hat[idx]

        def cluster_neg_post(u_arr: np.ndarray) -> float:
            u = float(u_arr[0])
            eta = xb_j + u
            ll_j = float(np.sum(w_j * (y_j * eta - np.logaddexp(0.0, eta))))
            prior = -0.5 * (u ** 2) / max(1e-12, tau2)
            return -(ll_j + prior)

        res_u = optimize.minimize(cluster_neg_post, x0=np.array([0.0]), method="BFGS")
        u_hat = float(res_u.x[0])
        p_j = special.expit(xb_j + u_hat)
        info_j = float(np.sum(w_j * p_j * (1.0 - p_j))) + 1.0 / max(1e-12, tau2)
        se_u = math.sqrt(1.0 / info_j)
        ranef_rows.append(
            {
                "kode_bps": str(cluster_labels[j]),
                "u_hat": round(u_hat, 4),
                "u_se": round(se_u, 4),
                "or_cluster": round(math.exp(u_hat), 4),
                "ci_low": round(math.exp(u_hat - 1.96 * se_u), 4),
                "ci_high": round(math.exp(u_hat + 1.96 * se_u), 4),
            }
        )

    fit_stats = {
        "n": int(n_obs),
        "n_clusters": int(n_clusters),
        "converged": bool(opt.success),
        "tau2": round(tau2, 5),
        "tau": round(tau_hat, 5),
        "icc": round(icc, 5),
        "mor": round(mor, 4),
        "ll": round(ll_hat, 2),
        "aic": round(aic, 2),
        "bic": round(bic, 2),
    }
    return coef_df, fit_stats, pd.DataFrame(ranef_rows)
