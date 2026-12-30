"""Check page extraction on synthetic records. Run: pytest tests"""

import importlib.util
from pathlib import Path

import pandas as pd
import pytest

SCRIPT = Path(__file__).parent.parent / "scripts" / "build_page_visits.py"
spec = importlib.util.spec_from_file_location("build_page_visits", SCRIPT)
build = importlib.util.module_from_spec(spec)
spec.loader.exec_module(build)


def test_keeps_one_row_per_page(tmp_path):
    export = tmp_path / "web.csv"
    pd.DataFrame(
        {
            "caseid": [1, 1, 2],
            "private_domain": ["a.test", "a.test", None],
            "category": ["News", "News", None],
            "session_start_time": ["2022-06-01 09:00:00"] * 3,
            "page_duration": [10, 0, 99],
        }
    ).to_csv(export, index=False)

    pages = build.read_pages(export)

    assert pages["caseid"].tolist() == [1, 1, 2]
    assert pages["visit_duration"].tolist() == [10, 0, 99]


def test_rejects_session_exports(tmp_path):
    export = tmp_path / "desktop.csv"
    pd.DataFrame(
        {"caseid": [1], "private_domain": ["a.test"], "visit_duration": [10]}
    ).to_csv(export, index=False)

    with pytest.raises(ValueError):
        build.read_pages(export)
