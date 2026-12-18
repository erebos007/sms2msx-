"""Audit the staged sprite-table route and its unchanged logical trace."""
from pathlib import Path
import sys

from audit_bitmap_pair import audit_route, pair_page, rows
from test_published_cursor import rebase


def audit(base, candidate, directory):
    for zone in (0, 1):
        ref = directory/f'lancedirect-{zone}'
        trial = directory/f'staged-{zone}'
        trace = trial.with_suffix('.trace').read_bytes()
        assert len(trace) == 800*1153 and trace == ref.with_suffix('.trace').read_bytes()
        audit_route(base, ref, page_oracle=pair_page)
        audit_route(candidate, trial, page_oracle=pair_page)
        rebase(str(trial))
        events = rows(trial, '.stage')
        assert len(events) == len([row for row in rows(trial, '.cache') if row[0]=='present'])
        assert all(int(a[1]) != int(b[1]) for a, b in zip(events, events[1:]))
        assert 'warning:' not in trial.with_suffix('.stdout').read_text()
        print('PASS', len(events), 'stages; CE active at entry:', sum(int(row[2]) for row in events))


if __name__ == '__main__':
    audit(Path(sys.argv[1]).read_bytes(), Path(sys.argv[2]).read_bytes(), Path(sys.argv[3]))
