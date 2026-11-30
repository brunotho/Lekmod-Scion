"""Check a patch build from patch_layers.py: rows of reverted types equal v35.4, all other rows equal dev.

Usage: python tools/dev/patch_verify.py PATCH OUTDIR
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb, patch_layers as pl


def canon(rows):
    return sorted(tuple(sorted(r.items())) for r in rows)


patch, outdir = int(sys.argv[1]), sys.argv[2]
types = []
for n in (2, 3, 4):
    if n > patch:
        types += pl.read_layer(n)[0]
old = xmldb.load(xmldb.read_rev(xmldb.V354, pl.UNITS))
cur = xmldb.load(xmldb.read_file(pl.UNITS))
for db in (old, cur):
    for r in db.get("Policies", []):
        if r.get("PolicyBranchType") in types and r.get("Type") not in types:
            types.append(r["Type"])
built = xmldb.load(open(os.path.join(outdir, "CIV5Units.xml"), "rb").read())
tset = set(types)
bad = 0
for t in sorted(set(old) | set(cur) | set(built)):
    hit = lambda rows: [r for r in rows if tset & set(r.values())]
    miss = lambda rows: [r for r in rows if not (tset & set(r.values()))]
    if canon(hit(built.get(t, []))) != canon(hit(old.get(t, []))):
        print("REVERTED ROWS DIFFER FROM v35.4:", t); bad += 1
    if canon(miss(built.get(t, []))) != canon(miss(cur.get(t, []))):
        print("OTHER ROWS CHANGED:", t); bad += 1
print("ok" if not bad else "%d problems" % bad)
