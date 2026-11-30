"""Which changes since v35.4 does no later layer cover (= they ship in patch 1)?

Usage: python tools/dev/patch_coverage.py [TABLE ...] [--rows]
Without tables: per-table counts of uncovered changes. With tables: the uncovered changes themselves.
A change is a changed column of a typed row (Type, Column), or an added/removed link row.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb, patch_layers as pl

SKIP_COLS = ("Description", "Help", "Civilopedia", "Strategy", "PortraitIndex", "IconAtlas", "ShortDescription")


def changes(o, n):
    for t in sorted(set(o) | set(n)):
        ro, rn = o.get(t, []), n.get(t, [])
        if any("Type" in r for r in ro + rn):
            ot = {r.get("Type"): r for r in ro}
            nt = {r.get("Type"): r for r in rn}
            for ty in sorted(set(ot) | set(nt)):
                a, b = ot.get(ty), nt.get(ty)
                if a is None or b is None:
                    yield t, ("row", ty, "new" if a is None else "removed")
                    continue
                for c in sorted(set(a) | set(b)):
                    if a.get(c) != b.get(c) and not c.startswith(SKIP_COLS):
                        yield t, ("col", ty, c, a.get(c), b.get(c))
        else:
            so = [tuple(sorted(r.items())) for r in ro]
            sn = [tuple(sorted(r.items())) for r in rn]
            for r in so:
                if r not in sn:
                    yield t, ("link", "-", dict(r))
            for r in sn:
                if r not in so:
                    yield t, ("link", "+", dict(r))


def main():
    o = xmldb.load(xmldb.read_rev(xmldb.V354, pl.UNITS))
    n = xmldb.load(xmldb.read_file(pl.UNITS))
    entries = []
    for L in (2, 3, 4):
        entries += pl.read_layer(L)[0]
    pl.expand_types(entries, (o, n))
    whole, tbl, cols = pl.split_entries(entries)
    colset = set(cols)
    want = [a for a in sys.argv[1:] if not a.startswith("--")]
    from collections import Counter
    cnt, tot = Counter(), Counter()
    for t, ch in changes(o, n):
        sel = pl.selector(whole, tbl, t)
        if ch[0] == "row":
            row = {"Type": ch[1]}
            covered = sel(row)
        elif ch[0] == "col":
            covered = sel({"Type": ch[1]}) or (ch[1], ch[2]) in colset
        else:
            covered = sel(ch[2])
        tot[t] += 1
        if covered:
            continue
        cnt[t] += 1
        if t in want:
            print(t, ch[:2] + tuple(x if isinstance(x, dict) else str(x)[:140] for x in ch[2:]))
    if not want:
        for t, c in cnt.most_common():
            print("%5d / %5d  %s" % (c, tot[t], t))


if __name__ == "__main__":
    main()
