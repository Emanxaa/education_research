"""
Phase 5 (Python Side-by-Side): Manuscript & Publication Pre-Flight QA Audit
Target Venue: Informatics in Education (Vilnius University, Scopus Q1 Education / Q2 CS).
Audits:
  1. Phase 1-4 Empirical Output & Convergence Readiness (`tables/*.csv`, `figures/*.png`)
  2. Python vs R Cross-Language Coefficient Parity (`ClusterGLM` vs `survey::svyglm`, `GLMM`)
  3. Structured Abstract & Contribution Box Word Limits (150-250 / <=150 words)
  4. Valid DOI Formatting & Placeholder Detection (`https://doi.org/10.*`)
  5. Observational Non-Causal Wording Lint & Ground-Truth Sample-Size Consistency
"""

from __future__ import annotations

import argparse
import re
import sqlite3
from pathlib import Path
from typing import Dict, List, Tuple

import pandas as pd


def find_repo_root(start: Path) -> Path:
    cur = start.resolve()
    if cur.is_file():
        cur = cur.parent
    for cand in [cur, *cur.parents]:
        if (cand / "config" / "master_wilayah.json").exists() and (cand / "data").exists():
            return cand
    return cur.parents[3]


def check_artifacts_and_parity(repo: Path, tables_dir: Path) -> List[Dict[str, str]]:
    checks: List[Dict[str, str]] = []

    required_files = [
        tables_dir / "table1_weighted_descriptive_2020_2023.csv",
        tables_dir / "table_eda_disparity_tests.csv",
        tables_dir / "py_track_a_fit.csv",
        tables_dir / "r_track_a_fit.csv",
        tables_dir / "py_track_b_fit.csv",
        tables_dir / "r_track_b_fit.csv",
        tables_dir / "py_diagnostics_vif_auc.csv",
        tables_dir / "r_diagnostics_vif_auc.csv",
        tables_dir / "py_sensitivity_summary.csv",
        tables_dir / "r_sensitivity_summary.csv",
        repo / "figures" / "py_fig4_predicted_margins.png",
        repo / "figures" / "r_fig4_predicted_margins.png",
        repo / "figures" / "py_fig5_caterpillar_27_kabkota.png",
        repo / "figures" / "r_fig5_caterpillar_27_kabkota.png",
    ]
    missing = [str(p.relative_to(repo)) for p in required_files if not p.exists()]
    checks.append(
        {
            "check_id": "QA1_Empirical_Artifacts",
            "status": "PASS" if not missing else "WARN",
            "detail": "All 14 Phase 2-4 Python & R outputs exist." if not missing else f"Missing: {', '.join(missing)}",
        }
    )

    # Convergence check
    fit_files = [tables_dir / f for f in ("py_track_a_fit.csv", "r_track_a_fit.csv", "py_track_b_fit.csv", "r_track_b_fit.csv") if (tables_dir / f).exists()]
    non_conv = []
    for fp in fit_files:
        df = pd.read_csv(fp)
        bad = df[df["converged"].astype(str).str.lower() != "true"]
        if len(bad) > 0:
            non_conv.append(f"{fp.name}:{list(bad['model'])}")
    checks.append(
        {
            "check_id": "QA2_Model_Convergence",
            "status": "PASS" if (fit_files and not non_conv) else "FAIL",
            "detail": f"All models across {len(fit_files)} fit tables converged." if not non_conv else f"Non-converged: {', '.join(non_conv)}",
        }
    )

    # Cross-language Survey GLM point-estimate parity
    if (tables_dir / "py_track_a_coef.csv").exists() and (tables_dir / "r_track_a_coef.csv").exists():
        py_a = pd.read_csv(tables_dir / "py_track_a_coef.csv")
        r_a = pd.read_csv(tables_dir / "r_track_a_coef.csv")
        py_sv = py_a[py_a["model"] == "M3_Context_Wave_SurveyGLM"][["term", "beta", "or"]].rename(columns={"beta": "py_beta", "or": "py_or"})
        r_sv = r_a[r_a["model"] == "M3_Context_Wave_SurveyGLM"][["term", "beta", "or"]].rename(columns={"beta": "r_beta", "or": "r_or"})
        # Normalize R term names (e.g., school_tierSenior_General -> school_tier[T.Senior_General])
        r_sv["term_norm"] = r_sv["term"].str.replace(
            r"^(school_tier|device_tier|exp_quintile_f|krt_edu_cat|tipe_wilayah|school_sector)(.+)$",
            r"\1[T.\2]",
            regex=True,
        ).str.replace("(Intercept)", "Intercept", regex=False)
        m = py_sv.merge(r_sv, left_on="term", right_on="term_norm", how="inner")
        max_beta_diff = float((m["py_beta"] - m["r_beta"]).abs().max()) if len(m) > 0 else float("nan")
        max_or_diff = float((m["py_or"] - m["r_or"]).abs().max()) if len(m) > 0 else float("nan")
        checks.append(
            {
                "check_id": "QA3_Py_vs_R_SurveyGLM_Parity",
                "status": "PASS" if (len(m) > 0 and max_beta_diff < 1e-3) else "WARN",
                "detail": f"Matched {len(m)} terms on M3 SurveyGLM; max |delta beta|={max_beta_diff:.6f}, max |delta OR|={max_or_diff:.6f}",
            }
        )

    # Cross-language main-effects VIF < 5 check (M1-M3; M4 uses centered product interactions)
    if (tables_dir / "py_diagnostics_vif_auc.csv").exists():
        vd = pd.read_csv(tables_dir / "py_diagnostics_vif_auc.csv")
        vd_main = vd[vd["model"] != "M4_Interactions"]
        max_vif = float(vd_main["max_vif"].dropna().max())
        checks.append(
            {
                "check_id": "QA4_Collinearity_VIF_Below_5",
                "status": "PASS" if max_vif < 5.0 else "WARN",
                "detail": f"Max observed main-effect VIF (M1-M3) = {max_vif:.3f} (threshold < 5.0).",
            }
        )
    return checks


def extract_section(text: str, heading_pattern: str) -> str:
    m = re.search(heading_pattern, text, flags=re.IGNORECASE | re.MULTILINE)
    if not m:
        return ""
    rest = text[m.end():]
    nxt = re.search(r"^\s{0,3}#{1,3}\s+", rest, flags=re.MULTILINE)
    return rest[: nxt.start()] if nxt else rest


def audit_manuscript_text(ms_files: List[Path], repo: Path) -> List[Dict[str, str]]:
    if not ms_files:
        return [
            {
                "check_id": "QA5_Manuscript_Draft_Presence",
                "status": "PENDING",
                "detail": "No markdown draft files in manuscript/ yet. Pre-flight empirical checks complete; ready for Phase 5 prose drafting.",
            }
        ]

    combined = "\n\n".join(p.read_text(encoding="utf-8", errors="ignore") for p in ms_files)
    checks: List[Dict[str, str]] = []

    # 1. Informatics in Education structured abstract & contribution box
    abs_txt = extract_section(combined, r"^\s{0,3}#{1,3}\s+Abstract\b.*$")
    abs_words = len(re.findall(r"\b\w+(?:[-']\w+)*\b", abs_txt))
    subheads_ok = all(
        re.search(rf"\b{k}\b", abs_txt, flags=re.IGNORECASE)
        for k in ("Problem and aim", "Approach", "Findings", "Conclusions")
    )
    checks.append(
        {
            "check_id": "QA5_Structured_Abstract",
            "status": "PASS" if (subheads_ok and 150 <= abs_words <= 250) else "WARN",
            "detail": f"Abstract words={abs_words} (target 150-250); required subheads present={subheads_ok}.",
        }
    )

    contrib_txt = extract_section(combined, r"^\s{0,3}#{1,3}\s+Contribution and implications\b.*$")
    contrib_words = len(re.findall(r"\b\w+(?:[-']\w+)*\b", contrib_txt))
    checks.append(
        {
            "check_id": "QA6_Contribution_And_Implications",
            "status": "PASS" if (contrib_words > 0 and contrib_words <= 150) else "WARN",
            "detail": f"Contribution & implications words={contrib_words} (max 150 words).",
        }
    )

    # 2. Required IMRAD sections
    req_secs = ("Introduction", "Method", "Result", "Discussion", "Conclusion", "Reference")
    missing_secs = [s for s in req_secs if not re.search(rf"^\s{{0,3}}#{{1,3}}\s+.*{s}", combined, flags=re.I | re.M)]
    checks.append(
        {
            "check_id": "QA7_IMRAD_Structure",
            "status": "PASS" if not missing_secs else "FAIL",
            "detail": "All IMRAD + Reference sections detected." if not missing_secs else f"Missing sections: {', '.join(missing_secs)}",
        }
    )

    # 3. DOI integrity & zero placeholder check
    placeholders = re.findall(r"(?:10\.xxxx|\[citation needed\]|\bTODO\b|\bTBD\b|PLACEHOLDER)", combined, flags=re.I)
    dois = re.findall(r"https?://doi\.org/10\.\d{4,9}/[-._;()/:A-Za-z0-9]+", combined)
    checks.append(
        {
            "check_id": "QA8_Citation_DOI_Hygiene",
            "status": "FAIL" if placeholders else ("PASS" if dois else "WARN"),
            "detail": f"Valid DOIs found={len(dois)}; placeholders flagged={len(placeholders)}.",
        }
    )

    # 4. Non-causal wording check (skip negations like "non-causal", "not causal", "cannot infer causality")
    causal_hits: List[str] = []
    for i, line in enumerate(combined.splitlines(), 1):
        low = line.lower()
        if any(neg in low for neg in ("non-causal", "cannot establish causal", "do not claim causal", "not causal", "observational", "bukan kausal")):
            continue
        if re.search(r"\b(causally|causes|caused|proves|proved|proving)\b", low):
            causal_hits.append(f"L{i}")
    checks.append(
        {
            "check_id": "QA9_Non_Causal_Wording",
            "status": "PASS" if not causal_hits else "WARN",
            "detail": "Zero unhedged causal claims detected." if not causal_hits else f"Check causal wording at lines: {', '.join(causal_hits[:10])}",
        }
    )

    # 5. Ground-truth N parity against SQLite
    db_path = repo / "data" / "master_j2_t1_digital_learning.sqlite"
    with sqlite3.connect(db_path) as conn:
        n_a = conn.execute("SELECT COUNT(*) FROM fact_secondary_students WHERE in_track_a_formal=1").fetchone()[0]
        n_b = conn.execute("SELECT COUNT(*) FROM fact_secondary_students WHERE in_track_b_formal=1").fetchone()[0]
    has_na = f"{n_a:,}" in combined or str(n_a) in combined
    has_nb = f"{n_b:,}" in combined or str(n_b) in combined
    checks.append(
        {
            "check_id": "QA10_Ground_Truth_Sample_Sizes",
            "status": "PASS" if (has_na and has_nb) else "WARN",
            "detail": f"Expected Track A N={n_a:,} (found={has_na}) and Track B N={n_b:,} (found={has_nb}).",
        }
    )
    return checks


def main() -> int:
    parser = argparse.ArgumentParser(description="Phase 5 Manuscript & Empirical Pre-Flight QA Audit (Python)")
    parser.add_argument("--manuscript-dir", default=None, help="Directory with manuscript *.md files")
    parser.add_argument("--tables-dir", default=None, help="Directory containing Phase 2-4 output tables")
    parser.add_argument("--strict", action="store_true", help="Exit 1 if any FAIL or PENDING check exists")
    args = parser.parse_args()

    repo = find_repo_root(Path(__file__).resolve())
    tables_dir = Path(args.tables_dir) if args.tables_dir else repo / "tables"
    ms_dir = Path(args.manuscript_dir) if args.manuscript_dir else repo / "manuscript"

    ms_files = sorted(ms_dir.glob("*.md")) if ms_dir.exists() else []
    results = check_artifacts_and_parity(repo, tables_dir) + audit_manuscript_text(ms_files, repo)

    df_res = pd.DataFrame(results)
    tables_dir.mkdir(parents=True, exist_ok=True)
    df_res.to_csv(tables_dir / "py_manuscript_qa_audit.csv", index=False)

    print("=== PYTHON PHASE 5 MANUSCRIPT PRE-FLIGHT QA AUDIT ===")
    print(df_res.to_string(index=False))

    n_fail = int((df_res["status"] == "FAIL").sum())
    n_pend = int((df_res["status"] == "PENDING").sum())
    if args.strict and (n_fail > 0 or n_pend > 0):
        return 1
    return 1 if n_fail > 0 else 0


if __name__ == "__main__":
    raise SystemExit(main())
