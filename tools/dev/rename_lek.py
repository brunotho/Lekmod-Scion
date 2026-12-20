"""Rename our own Lek-named identifiers to plain names (user, 2026-12-20: before 1.0.0, rename what a search can trace).

usage: python tools/dev/rename_lek.py [--apply]     (without --apply: dry run, writes the plan to stdout)

Rules (token by token, also inside strings and comments):
  TXT_KEY_LEKMOD_X -> TXT_KEY_X     A_LEKMOD_X -> A_X     LEKMOD_X -> X     X_LEKMOD -> X
  LEK_X -> X     ...Lekmod... -> ......  (CamelCase: LekmodFoo, m_iLekmodFoo, lLekmodFoo)     LekFoo -> Foo
Never renamed:
  - names that exist in LEKMOD v35.4 (upstream's own names, so merges and the v35.4 comparisons keep working)
  - file names (Lekmod_version, LekmodPromotionTemplates, textures ...) and the words Lekmod / LEKMOD / Lekmap alone
  - a name whose new name already exists anywhere (the game's Assets, VS2008/SDK headers, the loaded database,
    the repo); families (a prefix built at runtime, "LekmodPromo" .. i, X and X_HELP, Method(X) and lX) go together
Files: every tracked text file except LICENSE, docs/claude_session_log.md, the old Lekmap/ folder, LekmodInstaller/
and the non-Lua files under LEKMOD/Art (not loaded by the game).
"""
import os, re, subprocess, sys, sqlite3, glob, collections

REPO = "C:/Users/bbruno/civ-tools/lek"
V354 = "201df6c5"
GAME = "C:/Program Files (x86)/Steam/steamapps/common/Sid Meier's Civilization V/Assets"
HEADERS = ["C:/Program Files (x86)/Microsoft Visual Studio 9.0/VC/include"] + glob.glob("C:/Program Files*/Microsoft SDKs/Windows/*/Include")
CACHE = os.path.expanduser("~/Documents/My Games/Sid Meier's Civilization 5/cache")
TOKEN = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
LEKISH = re.compile(r"lek", re.I)


def git(*a):
    return subprocess.run(["git", "-C", REPO] + list(a), capture_output=True).stdout


def in_scope(path):
    if path in ("LICENSE", "docs/claude_session_log.md", "tools/dev/rename_lek.py"):
        return False
    if path.startswith(("Lekmap/", "LekmodInstaller/", "website/data/civilopedia/")):
        return False
    if path.startswith("LEKMOD/Art/") and not path.lower().endswith(".lua"):
        return False
    return True


def text_files():
    out = {}
    for p in git("ls-files", "-z").decode("utf-8").split("\0"):
        if not p:
            continue
        full = os.path.join(REPO, p)
        if not os.path.isfile(full):
            continue
        b = open(full, "rb").read()
        if b"\0" in b[:8000]:
            continue
        out[p] = b
    return out


def tokens_of(b):
    return set(TOKEN.findall(b.decode("utf-8", "replace")))


def new_name(t):
    if t.startswith("TXT_KEY_LEKMOD_"):
        return "TXT_KEY_" + t[len("TXT_KEY_LEKMOD_"):]
    if "_LEKMOD_" in t:
        return t.replace("_LEKMOD_", "_", 1)
    if t.startswith("LEKMOD_"):
        return t[len("LEKMOD_"):]
    if t.endswith("_LEKMOD"):
        return t[:-len("_LEKMOD")]
    if t.startswith("LEK_"):
        return t[len("LEK_"):]
    if "Lekmod" in t and t != "Lekmod":
        return t.replace("Lekmod", "", 1)
    if re.match(r"Lek[A-Z]", t):
        return t[3:]
    return None


def main():
    apply = "--apply" in sys.argv
    files = text_files()
    scope = {p: b for p, b in files.items() if in_scope(p)}
    # the universe of names already taken
    taken = set()
    for p, b in files.items():
        taken |= tokens_of(b)
    for root in [GAME] + HEADERS:
        for dp, dn, fn in os.walk(root):
            for f in fn:
                if f.lower().endswith((".xml", ".lua", ".sql", ".h", ".inl", ".hpp")):
                    try:
                        taken |= tokens_of(open(os.path.join(dp, f), "rb").read())
                    except OSError:
                        pass
    for db in ("Civ5DebugDatabase.db", "Localization-Merged.db"):
        c = sqlite3.connect(os.path.join(CACHE, db))
        for (t, sql) in c.execute("select name, sql from sqlite_master where type='table'"):
            taken.add(t)
            taken |= set(TOKEN.findall(sql or ""))
        if db.startswith("Localization"):
            taken |= {r[0] for r in c.execute("select distinct Tag from LocalizedText")}
    # names upstream already had (v35.4)
    old = set()
    for p in git("ls-tree", "-r", "--name-only", V354).decode("utf-8").splitlines():
        b = git("show", "%s:%s" % (V354, p))
        if b"\0" in b[:8000]:
            continue
        old |= {t for t in tokens_of(b) if LEKISH.search(t)}
    # protected: file names and the bare words
    protected = {"Lekmod", "LEKMOD", "Lekmap", "LEKMAP", "Lek", "LEK", "LEKMOD_DLL", "WIP_LEKMOD", "LekmodInstaller"}
    for p in files:
        base = os.path.basename(p)
        for part in (base, base.split(".")[0], os.path.splitext(base)[0]):
            protected |= set(TOKEN.findall(part))
    for p in git("ls-files").decode("utf-8").splitlines():
        for seg in p.split("/"):
            protected |= set(TOKEN.findall(seg))
    cands = set()
    for p, b in scope.items():
        if p.endswith(".md") or p.startswith("docs/"):
            continue  # prose: renamed along, but it doesn't define names
        cands |= {t for t in tokens_of(b) if LEKISH.search(t)}
    plan, why = {}, {}
    for t in sorted(cands):
        if t in protected:
            why[t] = "protected"; continue
        if t in old:
            why[t] = "in v35.4"; continue
        n = new_name(t)
        if n is None:
            why[t] = "no rule"; continue
        if n == "" and not t.endswith("_"):
            why[t] = "empty"; continue
        if n and (n[0].isdigit() or LEKISH.search(n)):
            why[t] = "bad new name %s" % n; continue
        if n and len(n.strip("_")) < 4 and not t.endswith("_"):
            why[t] = "too short: %s" % n; continue
        plan[t] = n
    # collisions: the new name is taken by something else, or two old names give one new name
    bad = set()
    seen = collections.defaultdict(list)
    for t, n in plan.items():
        seen[n].append(t)
    for t, n in plan.items():
        if n and n in taken and n not in plan:
            bad.add(t); why[t] = "taken: %s" % n
        elif n and len(seen[n]) > 1:
            bad.add(t); why[t] = "two names -> %s" % n
        elif n and n in plan:  # the new name is itself an old name being renamed: order problem, skip
            bad.add(t); why[t] = "chain: %s" % n
    # families go together
    parent = {t: t for t in plan}
    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]; x = parent[x]
        return x
    def union(a, b):
        parent[find(a)] = find(b)
    keys = sorted(plan)
    for i, p in enumerate(keys):
        for q in keys[i + 1:]:
            if not q.startswith(p):
                break
            nxt = q[len(p)]
            if p.endswith("_") or nxt.isdigit() or nxt == "_":
                union(p, q)
        if "l" + p in plan:
            union(p, "l" + p)
    groups = collections.defaultdict(list)
    for t in plan:
        groups[find(t)].append(t)
    for g in groups.values():
        if any(t in bad for t in g):
            for t in g:
                if t not in bad:
                    why[t] = "family member skipped"
                bad.add(t)
    final = {t: n for t, n in plan.items() if t not in bad}
    # report
    reasons = collections.Counter(v.split(":")[0] for t, v in why.items())
    print("candidates %d, renamed %d, kept %d %s" % (len(cands), len(final), len(why), dict(reasons)))
    kept_ours = sorted(t for t, v in why.items() if v not in ("protected", "in v35.4", "no rule"))
    print("our names kept (collision etc.): %d" % len(kept_ours))
    for t in kept_ours:
        print("  KEEP %s (%s)" % (t, why[t]))
    if not apply:
        for t in sorted(final)[:4000]:
            print("  %s -> %s" % (t, final[t]))
        return
    changed = 0
    for p, b in scope.items():
        s = b.decode("utf-8", "surrogateescape")
        s2 = TOKEN.sub(lambda m: final.get(m.group(0), m.group(0)), s)
        if s2 != s:
            open(os.path.join(REPO, p), "wb").write(s2.encode("utf-8", "surrogateescape"))
            changed += 1
    print("files changed:", changed)


if __name__ == "__main__":
    main()
