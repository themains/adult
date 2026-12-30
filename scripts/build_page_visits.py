"""Extract page visits from the RealityMine web export.

The desktop and mobile exports summarize sessions whose pages are already in the
web export, so only the web export is counted.

Usage: python build_page_visits.py path/to/web_export
Writes ../adult-data/page_visits.csv.gz (individual records; do not commit).
"""

import sys
from pathlib import Path

import pandas as pd

OUTPUT = Path(__file__).parent.parent / "adult-data" / "page_visits.csv.gz"
COLUMNS = {
    "caseid": "caseid",
    "category": "category",
    "private_domain": "private_domain",
    "page_duration": "visit_duration",
    "session_start_time": "visit_time_local",
}


def read_pages(path):
    if Path(path).suffix == ".parquet":
        pages = pd.read_parquet(path, columns=list(COLUMNS))
    else:
        pages = pd.read_csv(path, usecols=list(COLUMNS), low_memory=False)
    return pages[list(COLUMNS)].rename(columns=COLUMNS)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    visits = read_pages(sys.argv[1])
    OUTPUT.parent.mkdir(exist_ok=True)
    visits.to_csv(OUTPUT, index=False)
    print(f"{len(visits):,} pages from {visits.caseid.nunique():,} people")
