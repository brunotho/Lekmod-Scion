"""Check a patch build from patch_layers.py: rows of reverted types equal v35.4, all other rows equal dev.

Usage: python tools/dev/patch_verify.py PATCH OUTDIR
"""
import os, re, sys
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
pl.expand_types(types, (old, cur))
built = xmldb.load(open(os.path.join(outdir, "CIV5Units.xml"), "rb").read())
lvl = [r for r in built.get("Defines", []) if r.get("Name") == "LEKMOD_PATCH_LEVEL"]
if [r.get("Value") for r in lvl] != [str(patch)]:
    print("LEKMOD_PATCH_LEVEL missing or wrong:", lvl)
built["Defines"] = [r for r in built.get("Defines", []) if r.get("Name") != "LEKMOD_PATCH_LEVEL"]
# era-rule costs (units_patch<P>.xml) replace the reverted Cost: compare against them instead of v35.4
up = os.path.join(pl.LAYER_DIR, "units_patch%d.xml" % patch)
if os.path.exists(up):
    era = {}
    for m in re.finditer(r'Type="(\w+)"/>\s*<Set Cost="(\d+)"', open(up, encoding="utf-8").read()):
        era[m.group(1)] = m.group(2)
    for r in old["Units"]:
        if r["Type"] in era:
            r["Cost"] = era[r["Type"]]
    print("expecting era-rule costs for %d units" % len(era))
whole, tbl, cols = pl.split_entries(types)
colset = {}
for ty, c in cols:
    colset.setdefault(ty, set()).add(c)
bad = 0


def strip(rows, ty_cols):
    """rows with the column-reverted columns removed (those are compared separately)."""
    out = []
    for r in rows:
        drop = ty_cols.get(r.get("Type"), set())
        out.append({k: v for k, v in r.items() if k not in drop})
    return out


for t in sorted(set(old) | set(cur) | set(built)):
    sel = pl.selector(whole, tbl, t)
    hit = lambda rows: [r for r in rows if sel(r)]
    miss = lambda rows: [r for r in rows if not sel(r)]
    if canon(hit(built.get(t, []))) != canon(hit(old.get(t, []))):
        print("REVERTED ROWS DIFFER FROM v35.4:", t); bad += 1
    if canon(strip(miss(built.get(t, [])), colset)) != canon(strip(miss(cur.get(t, [])), colset)):
        print("OTHER ROWS CHANGED:", t); bad += 1
    for r in built.get(t, []):
        for c in colset.get(r.get("Type"), ()):
            o = [x for x in old.get(t, []) if x.get("Type") == r["Type"]]
            if o and c in o[0] and r.get(c) != o[0][c]:
                print("COLUMN NOT REVERTED: %s %s.%s" % (t, r["Type"], c)); bad += 1
print("ok" if not bad else "%d problems" % bad)
