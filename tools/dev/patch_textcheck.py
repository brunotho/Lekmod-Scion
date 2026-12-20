"""Texts of a patch build that name things the build doesn't have (new items of later patches).

Usage: python tools/dev/patch_textcheck.py PATCH BUILD_DIR [--all]
BUILD_DIR holds the CIV5Units.xml / CIV5Units_Mongol.xml written by patch_layers.py build.
For every typed row that exists in dev but not in the build (removed new items), its name (Description text) is
looked up; every text of the build that contains that name as a word is reported, grouped by name.
Names shorter than 5 letters and very common words are skipped. --all lists every hit, else 6 per name.
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb, patch_layers as pl

COMMON = {"Recon", "Ranged", "Melee", "Siege", "Medic", "Cover", "March", "Charge", "Repair", "Discipline", "Mobility"}


def main():
    patch, outdir = int(sys.argv[1]), sys.argv[2]
    cur = xmldb.load(xmldb.read_file(pl.UNITS))
    built = xmldb.load(open(os.path.join(outdir, "CIV5Units.xml"), "rb").read())
    texts = {r["Tag"]: r.get("Text", "") for r in xmldb.load(open(os.path.join(outdir, "CIV5Units_Mongol.xml"), "rb").read()).get("Language_en_US", [])}
    gone = {}
    for t, rows in cur.items():
        if t in ("Language_en_US",):
            continue
        have = {r.get("Type") for r in built.get(t, [])}
        for r in rows:
            ty = r.get("Type")
            if ty and ty not in have and r.get("Description", "").startswith("TXT_KEY"):
                name = re.sub(r"\[[^\]]*\]", "", texts.get(r["Description"], "")).strip()
                if len(name) >= 5 and name not in COMMON:
                    gone.setdefault(name, ty)
    # only texts something in the build still shows: keys named by rows of the build, and our own UI keys
    used = {v for rows in built.values() for r in rows for v in r.values() if v.startswith("TXT_KEY_")}
    # our own keys (not in v35.4; they used to be recognised by a TXT_KEY_LEKMOD_ prefix, renamed 2026-12-20)
    v354 = {r["Tag"] for r in xmldb.load(xmldb.read_rev(xmldb.V354, pl.TEXTS)).get("Language_en_US", [])}
    rowkeys = {v for rows in cur.values() for r in rows for v in r.values() if v.startswith("TXT_KEY_")}
    used |= {t for t in texts if (t not in v354 and t not in rowkeys) or t.startswith("TXT_KEY_LEKMOD_")}
    hits = {}
    for name, ty in gone.items():
        pat = re.compile(r"(?<![A-Za-z])" + re.escape(name) + r"(?![A-Za-z])")
        for tag, txt in texts.items():
            if tag in used and pat.search(txt):
                hits.setdefault((name, ty), []).append(tag)
    for (name, ty), tags in sorted(hits.items()):
        show = tags if "--all" in sys.argv else tags[:6]
        print("%-28s %-38s %3d  %s" % (name[:28], ty[:38], len(tags), " ".join(show)))
    print("names removed: %d, names still mentioned: %d" % (len(gone), len(hits)))


if __name__ == "__main__":
    main()
