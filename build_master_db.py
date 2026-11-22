"""
Root compatibility entrypoint for Phase 1 Master DB Builder.
Canonical implementation lives in phases/fase_01_data_engineering/python/01_build_master_db.py.
"""

from __future__ import annotations

import importlib.util
import sys
from pathlib import Path

_CANONICAL = (
    Path(__file__).resolve().parent
    / "phases"
    / "fase_01_data_engineering"
    / "python"
    / "01_build_master_db.py"
)
_SPEC = importlib.util.spec_from_file_location("_phase1_build_master_db", _CANONICAL)
assert _SPEC and _SPEC.loader
_MOD = importlib.util.module_from_spec(_SPEC)
sys.modules[_SPEC.name] = _MOD
_SPEC.loader.exec_module(_MOD)

# Re-export symbols for scripts/tests importing `build_master_db` from repo root
for _sym in dir(_MOD):
    if not _sym.startswith("__"):
        globals()[_sym] = getattr(_MOD, _sym)

if __name__ == "__main__":
    _MOD.main()
