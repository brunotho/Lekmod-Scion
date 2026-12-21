"""Replay a GameData XML file (Delete / Row / Update / Replace, in file order) into tables of rows,
the way the game builds its database from the Override files.

    import xmldb
    db = xmldb.load(xmldb.read_file("LEKMOD/Override/CIV5Units.xml"))            # working tree
    old = xmldb.load(xmldb.read_rev("201df6c5", "LEKMOD/Override/CIV5Units.xml"))  # upstream v35.4
    db["Buildings"]  -> list of dicts (column -> text value)

CLI: python tools/dev/xmldb.py TYPE [TYPE ...]   rows mentioning TYPE in v35.4 vs now, per table.

Rows only hold the columns the XML sets (no Table defaults). Values are strings as written (whitespace
stripped). Base-game data not repeated in the Override files is not included.
"""
import os, re, subprocess, sys
from repo_paths import REPO, ASSETS, cache_db, repo  # machine-independent paths
import xml.etree.ElementTree as ET

V354 = "201df6c5"


def read_file(rel):
    return open(os.path.join(REPO, *rel.split("/")), "rb").read()


def read_rev(rev, rel):
    return subprocess.run(["git", "-C", REPO, "show", "%s:%s" % (rev, rel)], capture_output=True).stdout


class DB(dict):
    """table -> rows; .defaults = {table: {column: default}} from the <Table> definitions."""
    def __init__(self):
        dict.__init__(self)
        self.defaults = {}


def _row(el):
    d = {k: v for k, v in el.attrib.items()}
    for c in el:
        d[c.tag] = (c.text or "").strip()
    return d


def _match(row, where):
    return all(row.get(k) == v for k, v in where.items())


def load(data):
    data = re.sub(rb"<!--.*?-->", b"", data, flags=re.S)
    root = ET.fromstring(data)
    db = DB()
    tagged = {}  # text tables: Tag -> row (Replace / Row Tag= would be quadratic on a list)
    for tbl in root:
        name = tbl.tag
        if name == "Table":
            cols = db.defaults.setdefault(tbl.attrib.get("name"), {})
            for c in tbl.findall("Column"):
                if "default" in c.attrib:
                    v = c.attrib["default"]
                    cols[c.attrib["name"]] = {"0": "false", "1": "true"}.get(v, v) if c.attrib.get("type") == "boolean" else v
            continue
        if name.startswith("Language_"):
            idx = tagged.setdefault(name, {})
            for op in tbl:
                tag = op.attrib.get("Tag")
                if op.tag in ("Row", "Replace") and tag:
                    idx[tag] = _row(op)
                elif op.tag == "Delete" and tag:
                    idx.pop(tag, None)
                elif op.tag == "Update":
                    for c in op:
                        if c.tag == "Where" and c.attrib.get("Tag") in idx:
                            for s in op.findall("Set"):
                                idx[c.attrib["Tag"]].update(s.attrib)
            continue
        rows = db.setdefault(name, [])
        for op in tbl:
            if op.tag == "Delete":
                if op.attrib:
                    rows[:] = [r for r in rows if not _match(r, op.attrib)]
                else:
                    rows.clear()
            elif op.tag == "Row":
                rows.append(_row(op))
            elif op.tag == "Replace":
                new = _row(op)
                key = {k: v for k, v in op.attrib.items()}
                rows[:] = [r for r in rows if not _match(r, key)]
                rows.append(new)
            elif op.tag == "Update":
                where = {}
                setv = {}
                for c in op:
                    if c.tag == "Where":
                        where.update(c.attrib)
                    elif c.tag == "Set":
                        setv.update(c.attrib)
                        for cc in c:
                            setv[cc.tag] = (cc.text or "").strip()
                for r in rows:
                    if _match(r, where):
                        r.update(setv)
    for name, idx in tagged.items():
        db[name] = list(idx.values())
    return db


def mentions(db, value):
    """{table: [rows]} of rows with any column equal to value."""
    out = {}
    for t, rows in db.items():
        hit = [r for r in rows if value in r.values()]
        if hit:
            out[t] = hit
    return out


if __name__ == "__main__":
    rel = "LEKMOD/Override/CIV5Units.xml"
    old = load(read_rev(V354, rel))
    new = load(read_file(rel))
    for ty in sys.argv[1:]:
        a, b = mentions(old, ty), mentions(new, ty)
        for t in sorted(set(a) | set(b)):
            ra = [sorted(r.items()) for r in a.get(t, [])]
            rb = [sorted(r.items()) for r in b.get(t, [])]
            if sorted(ra) == sorted(rb):
                continue
            print("## %s / %s" % (ty, t))
            for r in ra:
                if r not in rb:
                    print("  - v35.4:", dict(r))
            for r in rb:
                if r not in ra:
                    print("  + now:  ", dict(r))
