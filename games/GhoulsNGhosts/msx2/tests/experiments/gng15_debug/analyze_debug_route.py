"""Conservative classifier for local debugger traces; survival is not victory."""
import argparse
import collections
import json
from pathlib import Path


def analyze(route_path, writes_path, zone):
    route = [tuple(map(int, line.split()[:4])) for line in Path(route_path).read_text().splitlines() if line.strip()]
    states = collections.Counter()
    bypass = collections.Counter()
    recovery = 0
    for line in Path(writes_path).read_text().splitlines():
        p = line.split()
        if not p:
            continue
        if p[0] == "bypass":
            bypass[p[2]] += 1
        elif p[0] == "recovery":
            recovery += 1
        elif p[0].isdigit():
            states[int(p[-1])] += 1
    if not route:
        return {"result": "INCOMPLETE", "reason": "empty route"}
    tick, final_zone, x, y = route[-1]
    lethal = sum(states[s] for s in (5, 6, 7, 9))
    last = route[-8:]
    stalled = len(last) == 8 and len({(r[2], r[3]) for r in last}) == 1
    repeated = sum(bypass[s] for s in ("hazard", "death_alt"))
    if final_zone != zone:
        result = "ZONE_CHANGED_UNQUALIFIED"
    elif tick < 3600:
        result = "INCOMPLETE"
    elif lethal:
        result = "LETHAL_STATES_OBSERVED"
    elif stalled or repeated > tick // 2:
        result = "SURVIVAL_ONLY_STALLED_OR_HAZARD"
    else:
        result = "SURVIVAL_ONLY"
    return dict(result=result, tick=tick, final_zone=final_zone, final_x=x, final_y=y,
                x_range=[min(r[2] for r in route), max(r[2] for r in route)],
                y_range=[min(r[3] for r in route), max(r[3] for r in route)],
                lethal_writes=lethal, bypass=dict(bypass), recoveries=recovery,
                stalled=stalled, victory_verified=False)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("route")
    p.add_argument("writes")
    p.add_argument("zone", type=int)
    args = p.parse_args()
    print(json.dumps(analyze(args.route, args.writes, args.zone), indent=2))
