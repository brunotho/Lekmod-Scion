"""Compact per-type diff (v35.4 -> now) for every type of a layer, to review it against its changelog cards.

Usage: python tools/dev/layer_review.py N [TYPE ...]
For each type: changed columns of rows keyed by Type, and added (+) / removed (-) rows of other tables.
Texts are not shown.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb, patch_layers as pl

n = int(sys.argv[1])
types = sys.argv[2:] or pl.read_layer(n)[0]
old = xmldb.load(xmldb.read_rev(xmldb.V354, pl.UNITS))
new = xmldb.load(xmldb.read_file(pl.UNITS))
pl.expand_types(types, (old, new))


def short(r, ty):
    return ", ".join("%s=%s" % (k, v) for k, v in sorted(r.items()) if v != ty)[:170]


seen = set()
for ty in types:
    if ty in seen:
        continue
    seen.add(ty)
    lines = []
    for t in sorted(set(old) | set(new)):
        ro = [r for r in old.get(t, []) if pl.belongs(r, {ty})]
        rn = [r for r in new.get(t, []) if pl.belongs(r, {ty})]
        if sorted(sorted(r.items()) for r in ro) == sorted(sorted(r.items()) for r in rn):
            continue
        if ro and rn and len(ro) == 1 and len(rn) == 1 and ro[0].get("Type") == ty == rn[0].get("Type"):
            a, b = ro[0], rn[0]
            ch = ["%s %s->%s" % (k, a.get(k, "_"), b.get(k, "_")) for k in sorted(set(a) | set(b))
                  if a.get(k) != b.get(k) and not k.startswith(("Description", "Help", "Civilopedia", "Strategy"))]
            if ch:
                lines.append("  %s: %s" % (t, "; ".join(ch)[:400]))
            continue
        so = [sorted(r.items()) for r in ro]
        sn = [sorted(r.items()) for r in rn]
        for r in ro:
            if sorted(r.items()) not in sn:
                lines.append("  - %s: %s" % (t, short(r, ty)))
        for r in rn:
            if sorted(r.items()) not in so:
                lines.append("  + %s: %s" % (t, short(r, ty)))
    print("## %s%s" % (ty, "" if lines else "  (no data change)"))
    print("\n".join(lines[:40]) + ("\n  ... %d more" % (len(lines) - 40) if len(lines) > 40 else ""))
