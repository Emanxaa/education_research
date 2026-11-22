"""
Non-mutating repository contract and CLI smoke tests for education_research (J2-T1).
Run via: python -m unittest discover -s tests -v
"""

from __future__ import annotations

import csv
import json
import subprocess
import sys
import unittest
from pathlib import Path
import pandas as pd

REPO_ROOT = Path(__file__).resolve().parents[1]
for rel in (
    Path("phases") / "fase_02_eda" / "python",
    Path("phases") / "fase_04_diagnostics_viz" / "python",
):
    p = str(REPO_ROOT / rel)
    if p not in sys.path:
        sys.path.insert(0, p)

from survey_utils import svy_diff_wald_test, svy_mean_ci  # noqa: E402
from importlib import import_module  # noqa: E402
_diag_mod = import_module("01_diagnostics_sensitivity")  # noqa: E402
mann_whitney_auc = _diag_mod.mann_whitney_auc


class TestRepositoryContracts(unittest.TestCase):
    def test_wilayah_reference_has_27_jabar_regencies(self) -> None:
        wilayah_path = REPO_ROOT / "config" / "master_wilayah.json"
        self.assertTrue(wilayah_path.exists(), "Missing config/master_wilayah.json")
        payload = json.loads(wilayah_path.read_text(encoding="utf-8"))
        jabar = payload["kabupaten_kota_jabar"]
        self.assertEqual(len(jabar), 27)
        codes = {item["kode_bps"] for item in jabar}
        self.assertEqual(len(codes), 27)
        self.assertTrue(all(code.startswith("32") for code in codes))

    def test_codebook_has_96_columns_across_6_tables(self) -> None:
        codebook_path = REPO_ROOT / "data" / "CODEBOOK.csv"
        self.assertTrue(codebook_path.exists(), "Missing data/CODEBOOK.csv")
        with open(codebook_path, "r", encoding="utf-8", newline="") as f:
            rows = list(csv.DictReader(f))
        self.assertEqual(len(rows), 96)
        tables = {row["table_name"] for row in rows}
        self.assertEqual(
            tables,
            {
                "dim_wilayah",
                "dim_gelombang",
                "fact_household_context",
                "fact_secondary_students",
                "agg_kabkota_wave_summary",
                "qa_audit_log",
            },
        )

    def test_build_master_db_cli_help_and_missing_root_error(self) -> None:
        script = REPO_ROOT / "build_master_db.py"
        help_res = subprocess.run(
            [sys.executable, str(script), "--help"],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(help_res.returncode, 0, help_res.stderr)
        self.assertIn("--susenas-root", help_res.stdout)

        fail_res = subprocess.run(
            [sys.executable, str(script), "--susenas-root", str(REPO_ROOT / "nonexistent_raw_dir")],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertNotEqual(fail_res.returncode, 0)
        self.assertIn("SUSENAS_ROOT not found", fail_res.stderr)

    def test_agg_kabkota_summary_has_108_cells(self) -> None:
        agg_path = REPO_ROOT / "data" / "agg_kabkota_wave_summary.csv"
        self.assertTrue(agg_path.exists(), "Missing data/agg_kabkota_wave_summary.csv")
        with open(agg_path, "r", encoding="utf-8", newline="") as f:
            rows = list(csv.DictReader(f))
        self.assertEqual(len(rows), 108)

    def test_survey_utils_weighted_ci_and_wald(self) -> None:
        df_syn = pd.DataFrame(
            {
                "strata_code": [11, 11, 11, 11, 21, 21],
                "psu_wi1": ["p1", "p1", "p2", "p2", "p3", "p3"],
                "weind": [2.0, 2.0, 4.0, 4.0, 1.0, 1.0],
                "grp": [1, 1, 0, 0, 1, 0],
                "y": [1, 0, 0, 0, 1, 1],
            }
        )
        res = svy_mean_ci(df_syn, "y", scale=100.0)
        # Weighted sum: (2*1 + 2*0 + 4*0 + 4*0 + 1*1 + 1*1) / 14 = 4/14 = 28.5714%
        self.assertAlmostEqual(res["est"], 400.0 / 14.0, places=4)
        self.assertGreater(res["se"], 0.0)
        self.assertEqual(res["n"], 6)

        empty_res = svy_mean_ci(df_syn, "y", domain_mask=df_syn["grp"] == 99, scale=100.0)
        self.assertEqual(empty_res["n"], 0)

        wald = svy_diff_wald_test(df_syn, "y", df_syn["grp"] == 1, df_syn["grp"] == 0)
        self.assertIn("diff_pp", wald)
        self.assertIn("p_value", wald)

    def test_eda_notebook_and_outputs_exist(self) -> None:
        self.assertTrue((REPO_ROOT / "phases" / "fase_02_eda" / "python" / "01_eda_survey_weighted.ipynb").exists())
        self.assertTrue((REPO_ROOT / "tables" / "table1_weighted_descriptive_2020_2023.csv").exists())
        self.assertTrue((REPO_ROOT / "tables" / "table_eda_disparity_tests.csv").exists())
        for fig_name in [
            "eda_fig0_diagnostics.png",
            "eda_fig1_track_a_trends.png",
            "eda_fig2_track_b_ict_divides.png",
            "eda_fig3_kabkota_27_disparity.png",
        ]:
            self.assertTrue((REPO_ROOT / "figures" / fig_name).exists(), f"Missing {fig_name}")

    def test_five_phase_side_by_side_layout_and_auc_smoke(self) -> None:
        self.assertTrue((REPO_ROOT / "phases" / "README.md").exists())
        expected_pairs = [
            ("fase_01_data_engineering", ["01_build_master_db.py", "02_verify_master_db.py"], ["01_build_master_db.R", "02_verify_master_db.R"]),
            ("fase_02_eda", ["survey_utils.py", "01_eda_survey_weighted.ipynb"], ["survey_utils.R", "01_eda_survey_weighted.R"]),
            ("fase_03_modeling", ["modeling_utils.py", "01_track_a_multilevel.py", "02_track_b_ict_literacy.py"], ["modeling_utils.R", "01_track_a_multilevel.R", "02_track_b_ict_literacy.R"]),
            ("fase_04_diagnostics_viz", ["01_diagnostics_sensitivity.py", "02_apa_tables_figures.py"], ["01_diagnostics_sensitivity.R", "02_apa_tables_figures.R"]),
            ("fase_05_manuscript_audit", ["01_manuscript_qa_audit.py"], ["01_manuscript_qa_audit.R"]),
        ]
        for phase_dir, py_files, r_files in expected_pairs:
            pdir = REPO_ROOT / "phases" / phase_dir
            self.assertTrue((pdir / "README.md").exists(), f"Missing README in {phase_dir}")
            for pf in py_files:
                self.assertTrue((pdir / "python" / pf).exists(), f"Missing {phase_dir}/python/{pf}")
            for rf in r_files:
                self.assertTrue((pdir / "r" / rf).exists(), f"Missing {phase_dir}/r/{rf}")

        # Mann-Whitney Rank ROC-AUC exact sanity invariant
        auc_perfect = mann_whitney_auc([0, 0, 1, 1], [0.1, 0.2, 0.8, 0.9])
        auc_inv = mann_whitney_auc([0, 0, 1, 1], [0.9, 0.8, 0.2, 0.1])
        self.assertAlmostEqual(auc_perfect, 1.0, places=6)
        self.assertAlmostEqual(auc_inv, 0.0, places=6)


if __name__ == "__main__":
    unittest.main()
