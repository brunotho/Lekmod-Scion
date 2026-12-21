"""Build the revert block that takes later-patch topics back to LEKMOD v35.4 (patch split, 2026-11-30).

Layer files: patches/layer<N>.txt (N = 2, 3, 4) list what patch N brings; a build of patch P appends the
reverts of every layer > P. Lines:
    TYPE_NAME            every row mentioning it (any table) goes back to its v35.4 state
    TEXT:TXT_KEY_X       the text goes back to its v35.4 Override text (or is left out if v35.4 had none)
    KEEPTEXT:TXT_KEY_X   the text is NOT reverted although a reverted row uses it (split items: the current
                         text describes only the earlier patch's part; that earlier layer then lists TEXT:)
    DEFINE:LEKMOD_X      C++ switch to turn off (for the DLL build; listed only)
    # comment
Rows mentioning several listed types are restored once.

Usage:
    python tools/dev/patch_layers.py seed            print type keys found per patch in changelog card titles
    python tools/dev/patch_layers.py diff 4          what layer 4 changes (tables, row counts, new types)
    python tools/dev/patch_layers.py build 3 OUTDIR  write OUTDIR/CIV5Units.xml and CIV5Units_Mongol.xml for patch 3
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb
from repo_paths import ASSETS  # machine-independent paths

UNITS = "LEKMOD/Override/CIV5Units.xml"
TEXTS = "LEKMOD/Override/CIV5Units_Mongol.xml"
LAYER_DIR = os.path.join(xmldb.REPO, "patches")


def read_layer(n):
    types, texts, defines = [], [], []
    import glob
    files = sorted(glob.glob(os.path.join(LAYER_DIR, "layer%d.txt" % n)) + glob.glob(os.path.join(LAYER_DIR, "layer%d_*.txt" % n)))
    lines = [l for p in files for l in open(p, encoding="utf-8")]
    for line in lines:
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        if line.startswith("TEXT:"):
            texts.append(line[5:])
        elif line.startswith("KEEPTEXT:"):
            texts.append("-" + line[9:])
        elif line.startswith("DEFINE:"):
            defines.append(line[7:])
        else:
            types.append(line)
    return types, texts, defines


KEY = re.compile(r"^[A-Z][A-Z0-9]*_[A-Z0-9_]+$")


def esc(v):
    return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;")


def row_xml(r):
    return "\t\t<Row>\n" + "".join("\t\t\t<%s>%s</%s>\n" % (k, esc(v), k) for k, v in r.items()) + "\t\t</Row>\n"


def expand_types(types, dbs):
    """A policy branch brings all its policies, its opener (FreePolicy) and finisher (FreeFinishingPolicy)."""
    for db in dbs:
        for r in db.get("PolicyBranchTypes", []):
            if r.get("Type") in types:
                for k in ("FreePolicy", "FreeFinishingPolicy"):
                    if r.get(k) and r[k] not in types:
                        types.append(r[k])
        for r in db.get("Policies", []):
            if r.get("PolicyBranchType") in types and r.get("Type") not in types:
                types.append(r["Type"])
    # a new unit or building that is removed takes its new class along (a class whose default
    # unit/building doesn't exist would be left dangling)
    if len(dbs) == 2:
        old, new = dbs
        for tbl, ctbl, ccol, dcol in (("Units", "UnitClasses", "Class", "DefaultUnit"),
                                      ("Buildings", "BuildingClasses", "BuildingClass", "DefaultBuilding")):
            oldtypes = {r["Type"] for r in old.get(tbl, [])}
            oldclasses = {r["Type"] for r in old.get(ctbl, [])}
            default = {r["Type"]: r.get(dcol) for r in new.get(ctbl, [])}
            for r in new.get(tbl, []):
                c = r.get(ccol)
                if (r["Type"] in types and r["Type"] not in oldtypes and c and c not in oldclasses and c not in types
                        and default.get(c) == r["Type"]):  # only with the class's own default unit/building
                    types.append(c)
    return types


def belongs(r, tset):
    """A row with its own Type belongs to that type only (a wonder row naming a policy branch is the
    wonder's); a link row without Type belongs to every listed type it mentions."""
    if "Type" in r:
        return r["Type"] in tset
    return bool(tset & set(r.values()))


def split_entries(types):
    """Layer entries: TYPE (all its rows), TYPE@Table (its rows of one table), TYPE@Table=VALUE (its rows of
    that table that also contain VALUE, e.g. one free promotion of a unit), TYPE.Column (one value of its own
    row). Returns (whole types, {table: [(type, value or None)]}, [(type, column)])."""
    whole, tbl, col = [], {}, []
    for e in types:
        if "@" in e:
            ty, t = e.split("@", 1)
            v = None
            if "=" in t:
                t, v = t.split("=", 1)
            tbl.setdefault(t, []).append((ty, v))
        elif "." in e:
            col.append(tuple(e.split(".", 1)))
        else:
            whole.append(e)
    return whole, tbl, col


def selector(whole, tbl, t):
    """Predicate: does a row of table t belong to the entries?"""
    tset = set(whole) | {ty for ty, v in tbl.get(t, []) if v is None}
    pairs = [(ty, v) for ty, v in tbl.get(t, []) if v is not None]

    def sel(r):
        if belongs(r, tset):
            return True
        if pairs and "Type" not in r:
            vals = set(r.values())
            return any(ty in vals and v in vals for ty, v in pairs)
        return False
    return sel


def revert_units(types, old, new):
    """XML (without the GameData wrapper) restoring every row that belongs to one of types; plus notes."""
    whole, tbl, cols = split_entries(types)
    out, notes = [], []
    defaults = {t: dict(new.defaults.get(t, {}), **old.defaults.get(t, {})) for t in set(old.defaults) | set(new.defaults)}
    for ty, c in cols:
        for t in sorted(set(old) | set(new)):
            ro = [r for r in old.get(t, []) if r.get("Type") == ty]
            rn = [r for r in new.get(t, []) if r.get("Type") == ty]
            if not rn or c not in (set(rn[0]) | (set(ro[0]) if ro else set())):
                continue
            if not ro:
                notes.append("%s.%s: %s is new (no v35.4 row); column not reverted" % (ty, c, ty))
                continue
            v = ro[0].get(c, defaults.get(t, {}).get(c))
            if v is None:
                notes.append("%s.%s: no v35.4 value or default found" % (ty, c))
                continue
            if rn[0].get(c) != v:
                out.append('\t<%s>\n\t\t<Update>\n\t\t\t<Where Type="%s"/>\n\t\t\t<Set %s="%s"/>\n\t\t</Update>\n\t</%s>\n'
                           % (t, esc(ty), c, esc(v), t))
    for t in sorted(set(old) | set(new)):
        sel = selector(whole, tbl, t)
        ro = [r for r in old.get(t, []) if sel(r)]
        rn = [r for r in new.get(t, []) if sel(r)]
        if sorted(sorted(r.items()) for r in ro) == sorted(sorted(r.items()) for r in rn):
            continue
        # typed rows: delete by Type; link rows: delete each current row by its type-key columns (UNIT_X,
        # YIELD_FOOD...; numbers and booleans are left out: "true" in XML is 1 in the database)
        dels = sorted({'Type="%s"' % esc(r["Type"]) for r in rn if "Type" in r})
        dels += sorted({" ".join('%s="%s"' % (k, esc(v)) for k, v in sorted(r.items()) if KEY.match(v))
                        for r in rn if "Type" not in r})
        if "" in dels:
            raise SystemExit("%s: a row to revert has no type-key column, refusing to write <Delete />" % t)
        block = "".join('\t\t<Delete %s/>\n' % d for d in dels)
        block += "".join(row_xml(r) for r in ro)
        out.append("\t<%s>\n%s\t</%s>\n" % (t, block, t))
        if "ID" in (rn[0] if rn else {}) and not ro:
            notes.append("new rows with IDs removed from %s: %s" % (t, ", ".join(r.get("Type", "?") for r in rn)))
    return "".join(out), notes


GAME = ASSETS
_base = None


def base_texts():
    """en_US texts of the base game files that Lekmod's Override folder doesn't blank out."""
    global _base
    if _base is None:
        _base = {}
        blanked = {f.lower() for f in os.listdir(os.path.join(xmldb.REPO, "LEKMOD", "Override"))}
        if not os.path.isdir(GAME):
            sys.stderr.write("WARNING: base game Assets not found at %s: base-game texts are missing, so reverted texts may come out wrong (set CIV5_ASSETS)\n" % GAME)
        for d in ("Gameplay/XML/NewText/EN_US", "DLC/Expansion/Gameplay/XML/Text/en_US",
                  "DLC/Expansion2/Gameplay/XML/Text/en_US"):
            root = os.path.join(GAME, d)
            if not os.path.isdir(root):
                continue
            for f in sorted(os.listdir(root)):
                if f.lower() in blanked or not f.lower().endswith(".xml"):
                    continue
                s = open(os.path.join(root, f), "rb").read().decode("utf-8", "replace")
                s = re.sub(r"<!--.*?-->", "", s, flags=re.S)
                for tag, txt in re.findall(r'<(?:Row|Replace) Tag="([^"]+)"[^>]*>\s*<Text>(.*?)</Text>', s, re.S):
                    _base[tag] = txt.strip()
    return _base


def revert_texts(tags, old, new):
    oldt = {r.get("Tag"): r.get("Text", "") for r in old.get("Language_en_US", [])}
    newt = {r.get("Tag"): r.get("Text", "") for r in new.get("Language_en_US", [])}
    out, notes = [], []
    for tag in sorted(set(tags)):
        if tag in oldt:
            txt = esc(oldt[tag])
        elif tag in base_texts():
            txt = base_texts()[tag]  # already XML-escaped in its source file
        else:
            continue  # a new key: unused once its rows are reverted
        if tag in newt and esc(newt[tag]) == txt:
            continue
        out.append('\t\t<Replace Tag="%s">\n\t\t\t<Text>%s</Text>\n\t\t</Replace>\n' % (tag, txt))
    if not out:
        return "", notes
    return "\t<Language_en_US>\n" + "".join(out) + "\t</Language_en_US>\n", notes


def seed():
    import changelog_cards as c, patch_split as ps
    out = ps.classify()
    L, _ = c.load()
    titles = {}
    for s, e, t, tags in c.items(L):
        name = re.sub(r"\s*\(.*$", "", t).strip()
        keys = re.findall(r"\b[A-Z][A-Z0-9]*_[A-Z0-9_]+\b", t)
        keys += re.findall(r"^- (?:New|Reworked): (?:\{[^}]*\} )?([A-Z][A-Z0-9_]+)", "\n".join(L[s:e]), re.M)
        titles[name] = keys
    for p in (2, 3, 4):
        print("\n# ---- patch %d" % p)
        for sec, name, note in sorted(out[p]):
            print("# %s / %s" % (sec, name))
            for k in titles.get(name, []):
                print(k)


def extra_data_files(patch):
    """data appended after the reverts of patch <patch>: generated units_patch<P>.xml (split_units.py) and
    hand-written data_upto<N>_<name>.xml (for patches 1..N), in name order."""
    out = []
    up = os.path.join(LAYER_DIR, "units_patch%d.xml" % patch)
    if os.path.exists(up):
        out.append(up)
    for f in sorted(os.listdir(LAYER_DIR)):
        m = re.match(r"data_upto(\d)_\w+\.xml$", f)
        if m and patch <= int(m.group(1)):
            out.append(os.path.join(LAYER_DIR, f))
    return out


def main():
    cmd = sys.argv[1]
    if cmd == "seed":
        return seed()
    patch = int(sys.argv[2])
    layers = [n for n in (2, 3, 4) if n > patch] if cmd == "build" else [patch]
    types, texts, defines = [], [], []
    for n in layers:
        a, b, d = read_layer(n)
        types += a; texts += b; defines += d
    explicit = {t for t in texts if not t.startswith("-")}
    raw_u, raw_t = xmldb.read_file(UNITS), xmldb.read_file(TEXTS)
    old_u = xmldb.load(xmldb.read_rev(xmldb.V354, UNITS))
    new_u = xmldb.load(raw_u)
    expand_types(types, (old_u, new_u))
    # the texts of every restored or removed row follow automatically
    whole, tbl, _ = split_entries(types)
    for db in (old_u, new_u):
        for t, rows in db.items():
            sel = selector(whole, tbl, t)
            for r in rows:
                if sel(r):
                    texts += [v for v in r.values() if v.startswith("TXT_KEY_")]
    # sibling keys the UI finds by name, not through a row (the policy screen shows ..._CAP)
    for t in list(texts):
        if not t.startswith("-"):
            texts += [t + s for s in ("_CAP", "_SHORT", "_HELP", "_TEXT", "_STRATEGY", "_PEDIA", "_DESC")]
    # KEEPTEXT suppresses the automatic text revert; an explicit TEXT: (of a lower layer) still wins
    keep = {t[1:] for t in texts if t.startswith("-")} - set(explicit)
    texts = [t for t in texts if not t.startswith("-") and (t in explicit or t not in keep)]
    xu, notes = revert_units(types, old_u, new_u)
    xt, notes2 = revert_texts(texts, xmldb.load(xmldb.read_rev(xmldb.V354, TEXTS)), xmldb.load(raw_t))
    notes += notes2
    if cmd == "diff":
        print("layer %d: %d types, %d texts, defines off: %s" % (patch, len(types), len(texts), ", ".join(defines) or "-"))
        print("tables touched: %d" % xu.count("\t<", 0) if False else "tables touched: %d" % len(re.findall(r"^\t<(\w+)>$", xu, re.M)))
        for n in notes:
            print("NOTE:", n)
        return
    outdir = sys.argv[3]
    os.makedirs(outdir, exist_ok=True)
    # tooltips written for exactly this patch (split items; tools/dev/split_texts.py), after the reverts
    tp = os.path.join(LAYER_DIR, "texts_patch%d.xml" % patch)
    if os.path.exists(tp):
        body = re.sub(r"<!--.*?-->\n?", "", open(tp, encoding="utf-8").read(), flags=re.S)
        xt += "\t<Language_en_US>\n" + body + "\t</Language_en_US>\n"
    # era-rule costs of hand-costed units before their own patch (tools/dev/split_units.py), after the reverts
    for up in extra_data_files(patch):
        xu += re.sub(r"<!--.*?-->\n?", "", open(up, encoding="utf-8").read(), flags=re.S)
    # the DLL reads the patch level for rules that exist only in code (PatchLevel(), CvGlobals.h)
    xu += "\t<Defines>\n\t\t<Delete Name=\"PATCH_LEVEL\"/>\n\t\t<Row>\n\t\t\t<Name>PATCH_LEVEL</Name>\n" \
          "\t\t\t<Value>%d</Value>\n\t\t</Row>\n\t</Defines>\n" % patch
    for raw, x, name in ((raw_u, xu, "CIV5Units.xml"), (raw_t, xt, "CIV5Units_Mongol.xml")):
        crlf = b"\r\n" in raw
        s = raw.decode("utf-8")
        nl = "\r\n" if crlf else "\n"
        tag = "<!-- LEKMOD PATCH SPLIT: patch %d, layers %s reverted to v35.4 -->" % (patch, layers)
        i = s.rindex("</GameData>")
        s = s[:i] + tag + nl + x.replace("\n", nl) + s[i:]
        open(os.path.join(outdir, name), "wb").write(s.encode("utf-8"))
    print("patch %d written to %s; C++ switches to turn off: %s" % (patch, outdir, ", ".join(defines) or "-"))
    for n in notes:
        print("NOTE:", n)


if __name__ == "__main__":
    main()
