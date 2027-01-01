"""
Generate two publication-grade figures (300 DPI, Okabe-Ito palette) for Revision V1:
  1. `figures/fig0_conceptual_framework_toc.svg` & `.png`:
     Conceptual Framework & Theory of Change (Level-1, Level-2, RQ1-RQ4, SDG 4 boundary).
  2. `figures/r_fig6_track_b_predicted_margins.png`:
     Track B adjusted G-computation predicted probabilities (95% CI) contrasting
     Structured ICT Learning Participation (R812) vs Online Learning Participation (R811_H)
     across `device_tier` and `internet_at_home`.
"""

from __future__ import annotations

from pathlib import Path

import matplotlib.pyplot as plt
import matplotlib.patches as mpatches
from matplotlib.patches import FancyBboxPatch, FancyArrowPatch
import numpy as np
import pandas as pd

REPO = Path(__file__).resolve().parents[3]
FIG_DIR = REPO / "figures"
TAB_DIR = REPO / "tables"

BLUE = "#0072B2"
SKY = "#56B4E9"
ORANGE = "#E69F00"
VERM = "#D55E00"
GREEN = "#009E73"
DARK = "#1F2937"
SLATE = "#4B5563"
LIGHT_BG = "#F8FAFC"


def make_conceptual_framework():
    fig, ax = plt.subplots(figsize=(13.2, 6.2))
    ax.set_xlim(0, 100)
    ax.set_ylim(0, 56)
    ax.axis("off")
    fig.patch.set_facecolor("white")

    # Title
    ax.text(50, 53.0, "Conceptual Framework & Theory of Change: Digital Learning Divide in West Java (2020–2023)",
            ha="center", va="center", fontsize=12.5, fontweight="bold", color=DARK)
    ax.text(50, 49.8, "Two-level repeated cross-sectional framework mapping measured SUSENAS constructs (RQ1–RQ4) vs. unmeasured long-term SDG 4 outcomes",
            ha="center", va="center", fontsize=8.8, color=SLATE)

    def box(x, y, w, h, title, body, fc, ec, lw=1.4, ls="-", title_color=DARK, title_fs=8.8, body_fs=7.3, title_gap=1.6, body_y_bias=-1.4):
        p = FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.35,rounding_size=1.2",
                           facecolor=fc, edgecolor=ec, linewidth=lw, linestyle=ls)
        ax.add_patch(p)
        ax.text(x + w / 2, y + h - title_gap, title, ha="center", va="top",
                fontsize=title_fs, fontweight="bold", color=title_color, linespacing=1.18)
        ax.text(x + w / 2, y + h / 2 + body_y_bias, body, ha="center", va="center",
                fontsize=body_fs, color=DARK, linespacing=1.38)

    def arrow(x1, y1, x2, y2, color=SLATE, ls="-", lw=1.35):
        a = FancyArrowPatch((x1, y1), (x2, y2), arrowstyle="-|>,head_length=6,head_width=3.8",
                            color=color, linewidth=lw, linestyle=ls, mutation_scale=1.0)
        ax.add_patch(a)

    # Column Headers
    ax.text(18.5, 46.2, "MEASURED INPUTS (SUSENAS 2020–2023)", ha="center", va="center",
            fontsize=8.1, fontweight="bold", color=BLUE)
    ax.text(54.0, 46.2, "MEASURED OUTCOMES (NON-CAUSAL)", ha="center", va="center",
            fontsize=8.1, fontweight="bold", color=GREEN)
    ax.text(85.7, 46.2, "UNMEASURED IMPLICATIONS", ha="center", va="center",
            fontsize=8.1, fontweight="bold", color=VERM)

    # Dashed boundary separating measured vs unmeasured
    ax.plot([72.0, 72.0], [4.5, 47.0], linestyle="--", linewidth=1.2, color="#9CA3AF")

    # Left Column Boxes (Inputs)
    box(2.5, 32.2, 31.6, 11.4,
        "First-Level Digital Access  [RQ2]",
        "• Home internet (R810_A)\n• Device tier (R801/802, R807, R809):\n   PC/Laptop/Tablet vs. HP-Only vs. None\n• Sensitivity S4: School internet (R810_D)",
        "#EFF6FF", BLUE, title_fs=8.7, body_fs=7.2, title_gap=1.4, body_y_bias=-1.1)

    box(2.5, 19.0, 31.6, 11.4,
        "Level-1 Student, School & SES  [RQ3]",
        "• Tier: SMP/MTs, SMA/MA, SMK/MAK\n• Sector (2022–23): Public vs. Private (R611)\n• Age, gender, KIP/PIP social assistance\n• Expenditure quintile (Q1–Q5), HH head edu,\n   HH size, female HH head",
        "#F8FAFC", SLATE, title_fs=8.6, body_fs=7.1, title_gap=1.3, body_y_bias=-1.2)

    box(2.5, 5.8, 31.6, 11.4,
        "Level-2 District Context  [RQ4]",
        "• 27 Districts/Cities (Kabupaten & Kota)\n• Urban–rural residence (R105)\n• Random intercept (u₀ⱼ): ICC, MOR, PCV\n• Queen contiguity Global Moran’s I\n   (+ mgcv MRF spatial sensitivity)",
        "#FFFBEB", ORANGE, title_fs=8.7, body_fs=7.2, title_gap=1.3, body_y_bias=-1.2)

    # Center Column Boxes (Measured Outcomes)
    box(39.4, 30.8, 29.4, 12.8,
        "Y1: Online Learning Participation",
        "Track A (2020–23, N=28,556)\nTrack B (2022–23, N=14,063)\nR811_B → R811_H (wording shift noted)\n[RQ1: Inverted-U trajectory]\nSpatial clustering: Moran’s I sig.",
        "#ECFDF5", GREEN, title_color="#065F46", title_fs=8.5, body_fs=7.2, title_gap=1.4, body_y_bias=-1.1)

    box(39.4, 15.8, 29.4, 12.8,
        "Y2: Structured ICT Learning (R812)",
        "Track B (2022–23, N=14,063)\nFormal / non-formal curriculum-based\nICT study (excl. self-taught)\n[RQ1: −9.15 pp drop, 2022→2023]\nIdiosyncratic: Moran’s I non-sig.",
        "#F0F9FF", BLUE, title_color="#075985", title_fs=8.4, body_fs=7.2, title_gap=1.4, body_y_bias=-1.1)

    box(39.4, 5.8, 29.4, 8.2,
        "Supplementary Check (R811_K)",
        "Digital Content Creation (2022–23)\nCloud storage, online docs/sheets/slides\nTests device-affordance hypothesis",
        "#F5F3FF", "#6D28D9", lw=1.1, ls=":", title_color="#4C1D95", title_fs=8.3, body_fs=7.0, title_gap=1.2, body_y_bias=-1.1)

    # Right Column Boxes (Unmeasured SDG 4 Implications)
    box(74.8, 25.0, 22.0, 16.0,
        "Digital Competence\n(SDG 4.4.1 — Not Tested)",
        "Objective ICT & info\nliteracy skills (e.g.,\nIEA ICILS performance\nassessments).\nRequires direct testing\nbeyond SUSENAS R812.",
        "#FFF7ED", VERM, lw=1.3, ls="--", title_color="#9A3412", title_fs=8.4, body_fs=7.1, title_gap=1.5, body_y_bias=-2.1)

    box(74.8, 7.6, 22.0, 14.8,
        "Long-Term Equity\n(SDG 4.5 — Implication)",
        "Equitable tertiary &\nlabor-market pathways,\nreduced socioeconomic\ndigital divides.\nRequires longitudinal\n& impact evaluation.",
        "#FEF2F2", "#B91C1C", lw=1.3, ls="--", title_color="#991B1B", title_fs=8.4, body_fs=7.1, title_gap=1.5, body_y_bias=-2.1)

    # Arrows: Inputs -> Measured Outcomes
    arrow(34.5, 38.0, 38.9, 37.8, color=BLUE, lw=2.0)       # Internet dominates Y1
    arrow(34.5, 35.2, 38.9, 23.0, color=BLUE, lw=2.0)       # PC dominates Y2
    arrow(34.5, 25.0, 38.9, 34.0, color=SLATE, lw=1.2)
    arrow(34.5, 24.2, 38.9, 21.2, color=SLATE, lw=1.2)
    arrow(34.5, 12.0, 38.9, 32.0, color=ORANGE, lw=1.2)
    arrow(34.5, 11.4, 38.9, 19.2, color=ORANGE, lw=1.2)
    arrow(34.5, 34.0, 38.9, 9.9, color="#6D28D9", ls=":", lw=1.2)

    # Arrows: Measured Outcomes -> Unmeasured SDG Implications
    arrow(69.2, 35.5, 74.3, 33.5, color=VERM, ls="--", lw=1.3)
    arrow(69.2, 22.0, 74.3, 29.5, color=VERM, ls="--", lw=1.3)
    arrow(85.8, 24.5, 85.8, 23.0, color="#B91C1C", ls="--", lw=1.3)

    # Bottom Caption Note
    ax.text(50, 2.2,
            "Note: Solid boxes = constructs directly observed in SUSENAS March 2020–2023 (West Java). "
            "Dashed boxes = theoretical Theory-of-Change stages outside study measurement scope. "
            "Repeated cross-sectional design identifies statistical associations, not causal effects.",
            ha="center", va="center", fontsize=7.6, style="italic", color=SLATE)

    plt.tight_layout(pad=0.3)
    fig.savefig(FIG_DIR / "fig0_conceptual_framework_toc.svg", format="svg", bbox_inches="tight", facecolor="white")
    fig.savefig(FIG_DIR / "fig0_conceptual_framework_toc.png", format="png", dpi=300, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    print("Saved fig0_conceptual_framework_toc.{svg,png}")


def make_track_b_margins_figure():
    df = pd.read_csv(TAB_DIR / "r_predicted_margins_track_b.csv")
    df["level"] = df["level"].fillna("None").astype(str)

    fig, axes = plt.subplots(1, 2, figsize=(12.2, 5.0), sharey=True)
    fig.patch.set_facecolor("white")

    # Panel A: Device Tier
    ax = axes[0]
    dev_order = ["None", "HP_Only", "PC_Laptop_Tablet"]
    dev_labels = ["No Digital\nDevice", "HP-Only\n(Reference)", "PC / Laptop /\nTablet"]
    x = np.arange(len(dev_order))
    w = 0.34

    for idx, (out_key, out_lbl, col) in enumerate([
        ("ict_literacy", "Structured ICT Learning (R812)", BLUE),
        ("online_learning", "Online Learning (R811_H)", ORANGE),
    ]):
        sub = df[(df["outcome"] == out_key) & (df["metric_type"] == "predicted_prob") & (df["factor"] == "device_tier")].set_index("level").loc[dev_order]
        vals = sub["est_pct"].to_numpy()
        yerr_lo = vals - sub["ci_low"].to_numpy()
        yerr_hi = sub["ci_high"].to_numpy() - vals
        pos = x + (idx - 0.5) * w
        bars = ax.bar(pos, vals, width=w, color=col, edgecolor="white", linewidth=0.8, label=out_lbl, zorder=3)
        ax.errorbar(pos, vals, yerr=[yerr_lo, yerr_hi], fmt="none", ecolor=DARK, elinewidth=1.0, capsize=3.2, zorder=4)
        for p_x, v, hi in zip(pos, vals, sub["ci_high"].to_numpy()):
            ax.text(p_x, hi + 1.8, f"{v:.1f}%", ha="center", va="bottom", fontsize=8.3, fontweight="bold", color=DARK)

    ax.set_xticks(x)
    ax.set_xticklabels(dev_labels, fontsize=9.2)
    ax.set_ylim(0, 84)
    ax.set_ylabel("Adjusted Predicted Probability (%, 95% CI)", fontsize=9.8)
    ax.set_title("A. By Device Tier\n(R812 PC vs HP-Only AME = +26.5 pp; OL = +6.9 pp)", fontsize=10.2, fontweight="bold", color=DARK, pad=10)
    ax.grid(axis="y", color="#E5E7EB", linewidth=0.8, zorder=0)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)

    # Panel B: Home Internet Access
    ax = axes[1]
    net_order = ["No (0)", "Yes (1)"]
    net_labels = ["No Home Internet\n(0)", "Home Internet\nAccess (1)"]
    x2 = np.arange(len(net_order))

    for idx, (out_key, out_lbl, col) in enumerate([
        ("ict_literacy", "Structured ICT Learning (R812)", BLUE),
        ("online_learning", "Online Learning (R811_H)", ORANGE),
    ]):
        sub = df[(df["outcome"] == out_key) & (df["metric_type"] == "predicted_prob") & (df["factor"] == "internet_at_home")].set_index("level").loc[net_order]
        vals = sub["est_pct"].to_numpy()
        yerr_lo = vals - sub["ci_low"].to_numpy()
        yerr_hi = sub["ci_high"].to_numpy() - vals
        pos = x2 + (idx - 0.5) * w
        ax.bar(pos, vals, width=w, color=col, edgecolor="white", linewidth=0.8, label=out_lbl, zorder=3)
        ax.errorbar(pos, vals, yerr=[yerr_lo, yerr_hi], fmt="none", ecolor=DARK, elinewidth=1.0, capsize=3.2, zorder=4)
        for p_x, v, hi in zip(pos, vals, sub["ci_high"].to_numpy()):
            ax.text(p_x, hi + 1.8, f"{v:.1f}%", ha="center", va="bottom", fontsize=8.3, fontweight="bold", color=DARK)

    ax.set_xticks(x2)
    ax.set_xticklabels(net_labels, fontsize=9.2)
    ax.set_title("B. By Home Internet Access\n(OL Yes vs No AME = +22.3 pp; R812 = +5.1 pp)", fontsize=10.2, fontweight="bold", color=DARK, pad=10)
    ax.grid(axis="y", color="#E5E7EB", linewidth=0.8, zorder=0)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)

    handles, labels = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels, loc="upper center", bbox_to_anchor=(0.5, 0.99), ncol=2, frameon=False, fontsize=9.5)
    fig.suptitle("Divergent Adjusted Predicted Probabilities in Track B (2022–2023, N = 14,063; G-Computation)",
                 y=1.06, fontsize=11.8, fontweight="bold", color=DARK)
    fig.text(0.5, -0.02,
             "Source: SUSENAS March 2022–2023 (West Java formal secondary students). "
             "Counterfactual marginal probabilities from survey::svyglm M3 with delta-method 95% CIs (R = Python parity: max |Δ| = 0.000 pp).",
             ha="center", va="top", fontsize=7.6, style="italic", color=SLATE)

    plt.tight_layout(rect=[0, 0.01, 1, 0.93])
    out_p = FIG_DIR / "r_fig6_track_b_predicted_margins.png"
    fig.savefig(out_p, dpi=300, bbox_inches="tight", facecolor="white")
    plt.close(fig)
    print(f"Saved {out_p}")


if __name__ == "__main__":
    make_conceptual_framework()
    make_track_b_margins_figure()
