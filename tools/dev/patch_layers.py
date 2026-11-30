"""Build the revert block that takes later-patch topics back to LEKMOD v35.4 (patch split, 2026-11-30).

Layer files: patches/layer<N>.txt (N = 2, 3, 4) list what patch N brings; a build of patch P appends the
reverts of every layer > P. Lines:
    TYPE_NAME            every row mentioning it (any table) goes back to its v35.4 state
    TEXT:TXT_KEY_X       the text goes back to its v35.4 Override text (or is left out if v35.4 had none)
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

UNITS = "LEKMOD/Override/CIV5Units.xml"
TEXTS = "LEKMOD/Override/CIV5Units_Mongol.xml"
LAYER_DIR = os.path.join(xmldb.REPO, "patches")


def read_layer(n):
    types, texts, defines = [], [], []
    p = os.path.join(LAYER_DIR, "layer%d.txt" % n)
    if not os.path.exists(p):
        return types, texts, defines
    for line in open(p, encoding="utf-8"):
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        if line.startswith("TEXT:"):
            texts.append(line[5:])
        elif line.startswith("DEFINE:"):
            defines.append(line[7:])
        else:
            types.append(line)
    return types, texts, defines


def esc(v):
    return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace('"', "&quot;")


def row_xml(r):
    return "\t\t<Row>\n" + "".join("\t\t\t<%s>%s</%s>\n" % (k, esc(v), k) for k, v in r.items()) + "\t\t</Row>\n"


def revert_units(types, old, new):
    """XML (without the GameData wrapper) restoring every row that mentions one of types; plus notes."""
    tset = set(types)
    out, notes = [], []
    for t in sorted(set(old) | set(new)):
        ro = [r for r in old.get(t, []) if tset & set(r.values())]
        rn = [r for r in new.get(t, []) if tset & set(r.values())]
        if sorted(sorted(r.items()) for r in ro) == sorted(sorted(r.items()) for r in rn):
            continue
        dels = sorted({(k, v) for r in ro + rn for k, v in r.items() if v in tset})
        block = "".join('\t\t<Delete %s="%s"/>\n' % (k, esc(v)) for k, v in dels)
        block += "".join(row_xml(r) for r in ro)
        out.append("\t<%s>\n%s\t</%s>\n" % (t, block, t))
        if "ID" in (rn[0] if rn else {}) and not ro:
            notes.append("new rows with IDs removed from %s: %s" % (t, ", ".join(r.get("Type", "?") for r in rn)))
    return "".join(out), notes


GAME = r"C:\Program Files (x86)\Steam\steamapps\common\Sid Meier's Civilization V\Assets"
_base = None


def base_texts():
    """en_US texts of the base game files that Lekmod's Override folder doesn't blank out."""
    global _base
    if _base is None:
        _base = {}
        blanked = {f.lower() for f in os.listdir(os.path.join(xmldb.REPO, "LEKMOD", "Override"))}
        for d in (r"Gameplay\XML\NewText\EN_US", r"DLC\Expansion\Gameplay\XML\Text\en_US",
                  r"DLC\Expansion2\Gameplay\XML\Text\en_US"):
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
    raw_u, raw_t = xmldb.read_file(UNITS), xmldb.read_file(TEXTS)
    old_u = xmldb.load(xmldb.read_rev(xmldb.V354, UNITS))
    new_u = xmldb.load(raw_u)
    # a policy branch brings all its policies
    for db in (old_u, new_u):
        for r in db.get("Policies", []):
            if r.get("PolicyBranchType") in types and r.get("Type") not in types:
                types.append(r["Type"])
    # the texts of every restored or removed row follow automatically
    tset = set(types)
    for db in (old_u, new_u):
        for rows in db.values():
            for r in rows:
                if tset & set(r.values()):
                    texts += [v for v in r.values() if v.startswith("TXT_KEY_")]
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
