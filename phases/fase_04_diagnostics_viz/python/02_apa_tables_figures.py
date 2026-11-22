"""
Phase 4 (Python Side-by-Side): APA 7th Publication Tables & 300 DPI Model Visualizations.

Exports:
  Tables (`tables/`):
    - `py_table2_apa_track_a.{csv,md}`
    - `py_table3_apa_track_b.{csv,md}`
    - `py_predicted_margins_track_a.csv`
  Figures (`figures/`):
    - `py_fig4_predicted_margins.png` (300 DPI: SES x Wave & Device x Wave G-computation margins)
    - `py_fig5_caterpillar_27_kabkota.png` (300 DPI: Empirical Bayes residual ORs for 27 Kab/Kota)
"""

from __future__ import annotations

import math
import sqlite3
import sys
from pathlib import Path
from typing import Dict, List, Tuple

import matplotlib.pyplot as plt
import numpy as np
import pandas as pd
import patsy
from scipy import special, stats
from statsmodels.genmod import families
from statsmodels.genmod.generalized_linear_model import GLM

THIS_DIR = Path(__file__).resolve().parent
PHASE3_PY = THIS_DIR.parents[1] / "fase_03_modeling" / "python"
if str(PHASE3_PY) not in sys.path:
    sys.path.insert(0, str(PHASE3_PY))

from modeling_utils import find_repo_root, prepare_analytic_data


# Palette Okabe-Ito colorblind-safe
OKABE_BLUE = "#0072B2"
OKABE_SKY = "#56B4E9"
OKABE_ORANGE = "#E69F00"
OKABE_VERMILION = "#D55E00"
OKABE_GREEN = "#009E73"
SLATE_GREY = "#6B7280"

TERM_LABELS: Dict[str, str] = {
    "Intercept": "Intercept",
    "age_c": "Age (centered at 15)",
    "female": "Female (ref: Male)",
    "school_tier[T.Senior_General]": "School tier: Senior General (SMA/MA, ref: SMP)",
    "school_tier[T.Senior_Vocational]": "School tier: Senior Vocational (SMK/MAK, ref: SMP)",
    "school_sector[T.Swasta]": "School sector: Private (ref: Public)",
    "has_kip": "Has KIP social protection card",
    "has_pip": "Received PIP cash scholarship",
    "device_tier[T.None]": "Device: No digital device (ref: Phone only)",
    "device_tier[T.PC_Laptop_Tablet]": "Device: PC / Laptop / Tablet (ref: Phone only)",
    "internet_at_home": "Internet access at home",
    "exp_quintile_f[T.2]": "Expenditure Quintile 2 (ref: Q1 Poorest)",
    "exp_quintile_f[T.3]": "Expenditure Quintile 3 (Middle)",
    "exp_quintile_f[T.4]": "Expenditure Quintile 4",
    "exp_quintile_f[T.5]": "Expenditure Quintile 5 (Richest)",
    "krt_edu_cat[T.No_Primary]": "HH head education: < Primary (ref: Primary SD)",
    "krt_edu_cat[T.Junior_SMP]": "HH head education: Junior Secondary (SMP)",
    "krt_edu_cat[T.Senior_SMA_SMK]": "HH head education: Senior Secondary (SMA/SMK)",
    "krt_edu_cat[T.Tertiary_Univ]": "HH head education: Tertiary / University",
    "krt_female": "Female household head",
    "hh_size_c": "Household size (centered at 4)",
    "r105_urban": "Urban residence (ref: Rural)",
    "tipe_wilayah[T.KOTA]": "Municipality: Kota (ref: Kabupaten)",
    "y2021": "Wave 2021 (Peak PJJ, ref: 2020)",
    "y2022": "Wave 2022 (Transition, ref: 2020)",
    "y2023": "Wave 2023 (Post-pandemic)",
    "exp_quintile_c:y2021": "Interaction: SES linear x Wave 2021",
    "exp_quintile_c:y2022": "Interaction: SES linear x Wave 2022",
    "exp_quintile_c:y2023": "Interaction: SES linear x Wave 2023",
    "exp_quintile_c:r105_urban": "Interaction: SES linear x Urban",
    "has_computer_device:y2021": "Interaction: PC/Laptop x Wave 2021",
    "has_computer_device:y2022": "Interaction: PC/Laptop x Wave 2022",
    "has_computer_device:y2023": "Interaction: PC/Laptop x Wave 2023",
}


def canon_term(term: str) -> str:
    return ":".join(sorted(str(term).split(":")))


def stars_from_p(p: float) -> str:
    if pd.isna(p):
        return ""
    if p < 0.001:
        return "***"
    if p < 0.01:
        return "**"
    if p < 0.05:
        return "*"
    return ""


def fmt_or_ci(row: pd.Series) -> str:
    return f"{row['or']:.2f} [{row['ci_low']:.2f}, {row['ci_high']:.2f}]{stars_from_p(float(row['p_value']))}"


def build_apa_table(
    coef_df: pd.DataFrame,
    diag_df: pd.DataFrame,
    model_cols: List[Tuple[str, str, str]],
) -> pd.DataFrame:
    """Assemble APA 7th regression table with OR [95% CI] + fit block."""
    canon_map = {canon_term(k): v for k, v in TERM_LABELS.items()}
    ordered_terms = list(TERM_LABELS.keys())

    # Collect union of terms present across requested models
    present = set()
    for _, _, mkey in model_cols:
        sub = coef_df[coef_df["model"] == mkey]
        if "outcome" in sub.columns:
            pass
        present.update(canon_term(t) for t in sub["term"])

    rows: List[dict] = []
    for raw_t in ordered_terms:
        ct = canon_term(raw_t)
        if ct not in present:
            continue
        row = {"Variable / Statistic": canon_map.get(ct, raw_t)}
        for col_label, outcome_filter, mkey in model_cols:
            sub = coef_df[coef_df["model"] == mkey]
            if outcome_filter and "outcome" in sub.columns:
                sub = sub[sub["outcome"] == outcome_filter]
            match = sub[sub["term"].map(canon_term) == ct]
            row[col_label] = fmt_or_ci(match.iloc[0]) if len(match) > 0 else "-"
        rows.append(row)

    # Fit statistics block
    stat_defs = [
        ("Random variance tau^2", lambda d: f"{d['tau2']:.4f}"),
        ("ICC", lambda d: f"{d['icc']:.4f}"),
        ("Median Odds Ratio (MOR)", lambda d: f"{d['mor']:.3f}"),
        ("PCV vs Null (%)", lambda d: f"{d['pcv_pct']:.1f}%"),
        ("Conditional ROC-AUC", lambda d: f"{d['auc_conditional']:.3f}"),
        ("AIC", lambda d: f"{d['aic']:,.1f}"),
        ("BIC", lambda d: f"{d['bic']:,.1f}"),
        ("Observations (N)", lambda d: f"{int(d['n']):,}"),
    ]
    for sname, formatter in stat_defs:
        row = {"Variable / Statistic": sname}
        for col_label, outcome_filter, mkey in model_cols:
            base_m = mkey.replace("_SurveyGLM", "")
            dsub = diag_df[diag_df["model"] == base_m]
            if outcome_filter and "outcome" in dsub.columns:
                dsub = dsub[dsub["outcome"] == outcome_filter]
            if "_SurveyGLM" in mkey:
                row[col_label] = f"{int(dsub.iloc[0]['n']):,}" if (sname == "Observations (N)" and len(dsub) > 0) else "-"
            else:
                row[col_label] = formatter(dsub.iloc[0]) if len(dsub) > 0 else "-"
        rows.append(row)

    return pd.DataFrame(rows)


def compute_gcomp_margins_track_a(df_a: pd.DataFrame) -> pd.DataFrame:
    """
    Compute population-averaged predictive margins (G-computation) + exact PSU
    cluster-robust delta-method 95% CIs from Track A M4_Interactions.
    """
    fml = (
        "online_learning ~ age_c + female + school_tier + has_kip + has_pip + "
        "device_tier + internet_at_home + exp_quintile_f + krt_edu_cat + krt_female + hh_size_c + "
        "r105_urban + tipe_wilayah + y2021 + y2022 + y2023 + "
        "exp_quintile_c:y2021 + exp_quintile_c:y2022 + exp_quintile_c:y2023 + "
        "exp_quintile_c:r105_urban + "
        "has_computer_device:y2021 + has_computer_device:y2022 + has_computer_device:y2023"
    )
    ym, xm = patsy.dmatrices(fml, data=df_a, return_type="dataframe")
    design_info = xm.design_info
    y = ym.iloc[:, 0].to_numpy(dtype=float)
    x = xm.to_numpy(dtype=float)
    w = df_a["weind"].to_numpy(dtype=float)
    w_s = w / np.mean(w)

    res = GLM(y, x, family=families.Binomial(), freq_weights=w_s).fit()
    p_hat = res.mu
    wt_hess = w_s * p_hat * (1.0 - p_hat)
    bread = np.linalg.pinv((x.T * wt_hess) @ x)
    scores = x * (w_s * (y - p_hat))[:, None]
    codes, _ = pd.factorize(df_a["psu_wi1"], sort=False)
    m_psu = int(codes.max() + 1)
    c_scores = np.zeros((m_psu, x.shape[1]), dtype=float)
    np.add.at(c_scores, codes, scores)
    cov = bread @ ((m_psu / max(1, m_psu - 1)) * (c_scores.T @ c_scores)) @ bread
    beta = res.params

    w_sum = float(np.sum(w))

    def predict_margin(df_mod: pd.DataFrame) -> Tuple[float, float]:
        x_cf = np.asarray(patsy.build_design_matrices([design_info], df_mod)[0], dtype=float)
        p_cf = special.expit(x_cf @ beta)
        mean_p = float(np.sum(w * p_cf) / w_sum)
        grad = (w[:, None] * (p_cf * (1.0 - p_cf))[:, None] * x_cf).sum(axis=0) / w_sum
        se_p = math.sqrt(max(0.0, float(grad @ cov @ grad)))
        return mean_p * 100.0, se_p * 100.0

    rows: List[dict] = []
    years = [2020, 2021, 2022, 2023]

    # Grid 1: SES Quintiles (Q1, Q3, Q5) x Year
    ses_labels = {1: "Q1 (Poorest)", 3: "Q3 (Middle)", 5: "Q5 (Richest)"}
    for q in (1, 3, 5):
        for yr in years:
            cf = df_a.copy()
            cf["exp_quintile_f"] = pd.Categorical([q] * len(cf), categories=[1, 2, 3, 4, 5])
            cf["exp_quintile_c"] = float(q - 3)
            cf["y2021"] = int(yr == 2021)
            cf["y2022"] = int(yr == 2022)
            cf["y2023"] = int(yr == 2023)
            est, se = predict_margin(cf)
            rows.append(
                {
                    "panel": "SES_x_Wave",
                    "group": ses_labels[q],
                    "tahun": yr,
                    "prob_pct": round(est, 2),
                    "se_pct": round(se, 3),
                    "ci_low": round(est - 1.96 * se, 2),
                    "ci_high": round(est + 1.96 * se, 2),
                }
            )

    # Grid 2: Device Tier (PC_Laptop_Tablet vs HP_Only) x Year
    dev_labels = {"PC_Laptop_Tablet": "PC / Laptop / Tablet", "HP_Only": "HP-Only"}
    for dev in ("PC_Laptop_Tablet", "HP_Only"):
        for yr in years:
            cf = df_a.copy()
            cf["device_tier"] = pd.Categorical(
                [dev] * len(cf), categories=["HP_Only", "None", "PC_Laptop_Tablet"]
            )
            cf["has_computer_device"] = int(dev == "PC_Laptop_Tablet")
            cf["y2021"] = int(yr == 2021)
            cf["y2022"] = int(yr == 2022)
            cf["y2023"] = int(yr == 2023)
            est, se = predict_margin(cf)
            rows.append(
                {
                    "panel": "Device_x_Wave",
                    "group": dev_labels[dev],
                    "tahun": yr,
                    "prob_pct": round(est, 2),
                    "se_pct": round(se, 3),
                    "ci_low": round(est - 1.96 * se, 2),
                    "ci_high": round(est + 1.96 * se, 2),
                }
            )

    return pd.DataFrame(rows)


def plot_fig4_margins(df_marg: pd.DataFrame, out_path: Path) -> None:
    plt.rcParams.update({"font.sans-serif": "DejaVu Sans", "axes.spines.top": False, "axes.spines.right": False})
    fig, axes = plt.subplots(1, 2, figsize=(13.5, 5.4), sharey=True)

    # Panel A: SES x Wave
    ax = axes[0]
    p_a = df_marg[df_marg["panel"] == "SES_x_Wave"]
    style_a = {
        "Q1 (Poorest)": (OKABE_VERMILION, "o", "--"),
        "Q3 (Middle)": (OKABE_ORANGE, "s", "-."),
        "Q5 (Richest)": (OKABE_BLUE, "^", "-"),
    }
    for grp, (col, mrk, ls) in style_a.items():
        sub = p_a[p_a["group"] == grp].sort_values("tahun")
        ax.errorbar(
            sub["tahun"], sub["prob_pct"], yerr=1.96 * sub["se_pct"],
            color=col, marker=mrk, linestyle=ls, linewidth=2.3, markersize=7, capsize=4, label=grp
        )
    ax.set_title("A. SES Quintile x Wave Marginal Margins (Python)", fontweight="bold", loc="left", fontsize=11.5)
    ax.set_xlabel("Survey Wave")
    ax.set_ylabel("Predicted Probability of Online Learning (%)")
    ax.set_xticks([2020, 2021, 2022, 2023])
    ax.set_ylim(0, 98)
    ax.grid(axis="y", color="#E5E7EB", linewidth=0.8)
    ax.legend(frameon=False, loc="upper right", fontsize=9.5)

    # Panel B: Device x Wave
    ax = axes[1]
    p_b = df_marg[df_marg["panel"] == "Device_x_Wave"]
    style_b = {
        "PC / Laptop / Tablet": (OKABE_GREEN, "^", "-"),
        "HP-Only": (OKABE_SKY, "o", "--"),
    }
    for grp, (col, mrk, ls) in style_b.items():
        sub = p_b[p_b["group"] == grp].sort_values("tahun")
        ax.errorbar(
            sub["tahun"], sub["prob_pct"], yerr=1.96 * sub["se_pct"],
            color=col, marker=mrk, linestyle=ls, linewidth=2.3, markersize=7, capsize=4, label=grp
        )
        for _, r in sub.iterrows():
            offset = 3.2 if grp.startswith("PC") else -4.8
            ax.text(r["tahun"], r["prob_pct"] + offset, f"{r['prob_pct']:.1f}%", ha="center", fontsize=8.5, color=col, fontweight="bold")
    ax.set_title("B. Device Access x Wave Marginal Margins (Python)", fontweight="bold", loc="left", fontsize=11.5)
    ax.set_xlabel("Survey Wave")
    ax.set_xticks([2020, 2021, 2022, 2023])
    ax.grid(axis="y", color="#E5E7EB", linewidth=0.8)
    ax.legend(frameon=False, loc="upper right", fontsize=9.5)

    fig.suptitle(
        "Predicted Probabilities of Online Learning (Track A, G-Computation M4 with 95% Cluster CI)",
        fontsize=13, fontweight="bold", y=0.98
    )
    plt.tight_layout(rect=[0, 0, 1, 0.94])
    fig.savefig(out_path, dpi=300)
    plt.close(fig)


def plot_fig5_caterpillar(
    ranef_a: pd.DataFrame,
    fit_a: pd.DataFrame,
    ranef_b: pd.DataFrame,
    fit_b: pd.DataFrame,
    dim_w: pd.DataFrame,
    out_path: Path,
) -> None:
    plt.rcParams.update({"font.sans-serif": "DejaVu Sans", "axes.spines.top": False, "axes.spines.right": False})
    fig, axes = plt.subplots(1, 2, figsize=(14.5, 8.2))

    def prep(rdf: pd.DataFrame) -> pd.DataFrame:
        m = rdf.copy()
        m["kode_bps"] = m["kode_bps"].astype(str)
        m = m.merge(dim_w[["kode_bps", "nama_wilayah_std"]], on="kode_bps", how="left")
        m["status"] = np.where(
            m["ci_low"] > 1.0, "Overperforming (CI > 1)",
            np.where(m["ci_high"] < 1.0, "Lagging (CI < 1)", "Average (CI crosses 1)")
        )
        return m.sort_values("or_cluster", ascending=True).reset_index(drop=True)

    ra = prep(ranef_a[ranef_a["model"] == "M3_Context_Wave"])
    fa = fit_a[fit_a["model"] == "M3_Context_Wave"].iloc[0]

    rb = prep(ranef_b[(ranef_b["outcome"] == "ict_literacy") & (ranef_b["model"] == "M3_Context_Wave")])
    fb = fit_b[(fit_b["outcome"] == "ict_literacy") & (fit_b["model"] == "M3_Context_Wave")].iloc[0]

    pal = {
        "Overperforming (CI > 1)": OKABE_GREEN,
        "Average (CI crosses 1)": SLATE_GREY,
        "Lagging (CI < 1)": OKABE_VERMILION,
    }

    for ax, dfp, title in [
        (axes[0], ra, f"A. Track A Online Learning 2020-23 (ICC={fa['icc']:.3f}, MOR={fa['mor']:.2f})"),
        (axes[1], rb, f"B. Track B ICT Literacy 2022-23 (ICC={fb['icc']:.3f}, MOR={fb['mor']:.2f})"),
    ]:
        ax.axvline(1.0, color="#111827", linestyle="--", linewidth=1.2)
        y_pos = np.arange(len(dfp))
        for i, row in dfp.iterrows():
            col = pal[row["status"]]
            ax.plot([row["ci_low"], row["ci_high"]], [i, i], color=col, linewidth=1.8, alpha=0.85)
            ax.scatter(row["or_cluster"], i, color=col, s=38, zorder=3)
        ax.set_yticks(y_pos)
        ax.set_yticklabels(dfp["nama_wilayah_std"], fontsize=8.5)
        ax.set_xlabel("Cluster Residual Odds Ratio (exp(u_j), 95% EB CI)")
        ax.set_title(title, loc="left", fontweight="bold", fontsize=10.5)
        ax.grid(axis="x", color="#E5E7EB", linewidth=0.7)

    handles = [plt.Line2D([0], [0], color=v, marker="o", linestyle="-", linewidth=2, label=k) for k, v in pal.items()]
    fig.legend(handles=handles, loc="lower center", ncol=3, frameon=False, fontsize=9.5, bbox_to_anchor=(0.5, 0.01))
    fig.suptitle(
        "Unexplained Spatial Heterogeneity Across 27 West Java Districts/Cities (M3 Random Intercepts, Python)",
        fontsize=12.8, fontweight="bold", y=0.98
    )
    plt.tight_layout(rect=[0, 0.05, 1, 0.94])
    fig.savefig(out_path, dpi=300)
    plt.close(fig)


def write_md_table(df: pd.DataFrame, path: Path) -> None:
    cols = list(df.columns)
    lines = [
        "| " + " | ".join(cols) + " |",
        "| " + " | ".join(["---"] * len(cols)) + " |",
    ]
    for _, r in df.iterrows():
        lines.append("| " + " | ".join(str(r[c]) for c in cols) + " |")
    path.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    repo = find_repo_root(THIS_DIR)
    tables_dir = repo / "tables"
    figures_dir = repo / "figures"
    figures_dir.mkdir(parents=True, exist_ok=True)

    coef_a = pd.read_csv(tables_dir / "py_track_a_coef.csv")
    ranef_a = pd.read_csv(tables_dir / "py_track_a_ranef.csv")
    fit_a = pd.read_csv(tables_dir / "py_track_a_fit.csv")

    coef_b = pd.read_csv(tables_dir / "py_track_b_coef.csv")
    ranef_b = pd.read_csv(tables_dir / "py_track_b_ranef.csv")
    fit_b = pd.read_csv(tables_dir / "py_track_b_fit.csv")

    diag = pd.read_csv(tables_dir / "py_diagnostics_vif_auc.csv")

    # Table 2: Track A
    cols_a = [
        ("M1 Student", "", "M1_Student_School"),
        ("M2 +Device/SES", "", "M2_Device_SES"),
        ("M3 +Context/Wave", "", "M3_Context_Wave"),
        ("M4 +Interactions", "", "M4_Interactions"),
        ("M4 Survey GLM", "", "M4_Interactions_SurveyGLM"),
    ]
    t2 = build_apa_table(coef_a, diag[diag["track"] == "A"], cols_a)
    t2.to_csv(tables_dir / "py_table2_apa_track_a.csv", index=False)
    write_md_table(t2, tables_dir / "py_table2_apa_track_a.md")

    # Table 3: Track B comparison
    cols_b = [
        ("ICT M3 GLMM", "ict_literacy", "M3_Context_Wave"),
        ("ICT M4 GLMM", "ict_literacy", "M4_Interactions"),
        ("ICT M3 SurveyGLM", "ict_literacy", "M3_Context_Wave_SurveyGLM"),
        ("OL M3 GLMM", "online_learning", "M3_Context_Wave"),
        ("OL M4 GLMM", "online_learning", "M4_Interactions"),
        ("OL M3 SurveyGLM", "online_learning", "M3_Context_Wave_SurveyGLM"),
    ]
    t3 = build_apa_table(coef_b, diag[diag["track"] == "B"], cols_b)
    t3.to_csv(tables_dir / "py_table3_apa_track_b.csv", index=False)
    write_md_table(t3, tables_dir / "py_table3_apa_track_b.md")

    # Predictive Margins & Plots
    df_a = prepare_analytic_data("A")
    df_marg = compute_gcomp_margins_track_a(df_a)
    df_marg.to_csv(tables_dir / "py_predicted_margins_track_a.csv", index=False)
    plot_fig4_margins(df_marg, figures_dir / "py_fig4_predicted_margins.png")

    with sqlite3.connect(repo / "data" / "master_j2_t1_digital_learning.sqlite") as conn:
        dim_w = pd.read_sql_query("SELECT kode_bps, nama_wilayah_std FROM dim_wilayah", conn)

    plot_fig5_caterpillar(ranef_a, fit_a, ranef_b, fit_b, dim_w, figures_dir / "py_fig5_caterpillar_27_kabkota.png")

    print("=== PYTHON PHASE 4 APA TABLES & FIGURES GENERATED ===")
    print("Table 2 rows:", len(t2), "| Table 3 rows:", len(t3))
    print(df_marg.to_string(index=False))


if __name__ == "__main__":
    main()
