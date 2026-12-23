"""Verify bitmap-pair command proofs and normalize pair backups for page oracle."""
from collections import Counter
from pathlib import Path
import sys

from audit_snapshot import audit_route, rows, check_capture


def pair_page(cart, block):
    return check_capture(cart, block, bitmap_pairs=True)


def audit_commands(prefix):
    counts = Counter()
    pending = None
    for row in rows(prefix, '.pair'):
        event = row[0]
        if event == 'pair':
            counts['pairs'] += 1
        elif event == 'issue':
            assert pending is None
            pending = row[2]
            counts['issued_'+pending] += 1
        elif event == 'complete':
            assert pending == row[2]
            counts['completed_'+pending] += 1
            counts['verified_bytes'] += int(row[3])
            pending = None
        else:
            raise AssertionError(row)
    assert counts['pairs'] == counts['issued_backup'] == counts['issued_blit'] > 0
    assert counts['completed_restore'] > 0
    print(prefix.name, dict(counts), 'unfinished command at end', pending)


def main(base, candidate, directory, profile):
    for zone in (0, 1):
        paired_reference = profile.startswith(('hiddenpair','lance'))
        ref = directory / f'{"bitmappair" if paired_reference else "base"}-{zone}'
        trial = directory / f'{profile}-{zone}'
        witness = Path(str(ref) + '.trace').read_bytes()
        assert len(witness) == 800*1153 and witness == Path(str(trial) + '.trace').read_bytes()
        audit_route(base, ref, page_oracle=pair_page if paired_reference else check_capture)
        audit_route(candidate, trial, page_oracle=pair_page)
        audit_commands(trial)
        if profile == 'pairdirty' and zone == 1:
            from audit_dirty_candidate import verify_decisions
            verify_decisions(candidate, trial)
        if profile.startswith('hiddenpair'):
            from audit_snapshot import audit_snapshot
            audit_snapshot(trial, require_concurrency=False)
        if profile == 'hiddenpair-dirty' and zone == 1:
            from audit_dirty_candidate import verify_decisions
            verify_decisions(candidate, trial)


if __name__ == '__main__':
    main(Path(sys.argv[1]).read_bytes(), Path(sys.argv[2]).read_bytes(), Path(sys.argv[3]),
         sys.argv[4] if len(sys.argv)>4 else 'bitmappair')
