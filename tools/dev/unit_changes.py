"""Every unit changed since v35.4: changed Units columns and changed link tables (one line per unit).

Usage: python tools/dev/unit_changes.py [--summary]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb, patch_layers as pl

SKIP = ("Description", "Help", "Civilopedia", "Strategy", "PortraitIndex", "IconAtlas", "UnitArtInfo",
        "UnitFlagAtlas", "UnitFlagIconOffset", "MoveRate", "ShowInPedia")


def unit_changes():
    o = xmldb.load(xmldb.read_rev(xmldb.V354, pl.UNITS))
    n = xmldb.load(xmldb.read_file(pl.UNITS))
    ou = {r["Type"]: r for r in o["Units"]}
    nu = {r["Type"]: r for r in n["Units"]}
    out = {}
    for ty in sorted(set(ou) | set(nu)):
        a, b = ou.get(ty), nu.get(ty)
        cols = {}
        if a and b:
            cols = {k: (a.get(k), b.get(k)) for k in set(a) | set(b) if a.get(k) != b.get(k) and not k.startswith(SKIP)}
        tables = {}
        for t in sorted(set(o) | set(n)):
            if t == "Units" or not t.startswith("Unit"):
                continue
            ro = sorted(sorted(r.items()) for r in o.get(t, []) if r.get("UnitType") == ty)
            rn = sorted(sorted(r.items()) for r in n.get(t, []) if r.get("UnitType") == ty)
            if ro != rn:
                tables[t] = ([dict(r) for r in ro if r not in rn], [dict(r) for r in rn if r not in ro])
        if cols or tables or (a is None) != (b is None):
            out[ty] = {"new": a is None, "gone": b is None, "cols": cols, "tables": tables,
                       "domain": (b or a).get("Domain"), "class": (b or a).get("Class"), "row": b or a, "old": a}
    return out


if __name__ == "__main__":
    ch = unit_changes()
    from collections import Counter
    cc, tc = Counter(), Counter()
    for ty, d in ch.items():
        cc.update(d["cols"].keys())
        tc.update(d["tables"].keys())
        if "--summary" not in sys.argv:
            print("%s [%s]%s cols=%s tables=%s" % (ty, d["domain"], " NEW" if d["new"] else "",
                  {k: v for k, v in d["cols"].items()}, list(d["tables"])))
    print("units changed:", len(ch))
    print("columns:", cc.most_common())
    print("tables:", tc.most_common())
