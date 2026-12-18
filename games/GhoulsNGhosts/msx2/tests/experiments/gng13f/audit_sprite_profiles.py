"""Validate the new slot/pattern profiles using exact route captures."""
from pathlib import Path
from statistics import mean
import sys

from audit_bitmap_pair import audit_route, pair_page, rows
from test_published_cursor import rebase


def audit(directory, profile):
    cart = (directory/f'{profile}.rom').read_bytes()
    for zone in (0, 1):
        trial = directory/f'{profile}-{zone}'
        ref = directory/f'lancedirect-{zone}'
        trace = trial.with_suffix('.trace').read_bytes()
        assert len(trace) == 800*1153 and trace == ref.with_suffix('.trace').read_bytes()
        assert 'warning:' not in trial.with_suffix('.stdout').read_text()
        audit_route(cart, trial, page_oracle=pair_page)
        rebase(str(trial))
        cells = rows(trial, '.split')
        assert cells
        sat = [float(row[2])*1000 for row in rows(trial, '.timing') if row[0]=='sat']
        print(len(cells), 'exact cells; mean SAT ms', round(mean(sat), 3))


if __name__ == '__main__':
    audit(Path(sys.argv[1]), sys.argv[2])
