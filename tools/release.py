"""Prepare and package a Lekmod Scion release (the map ships inside the mod since 2026-11-27).

usage:
  python tools/release.py check   1.0.0    checks only: version numbers, changelog, map logs, clean tree
  python tools/release.py prepare 1.0.0    renames "## UNRELEASED (...)" to "## 1.0.0 (<date>)" in changelog.txt,
                                           opens a new empty UNRELEASED block, sets the release date in
                                           scion_versions.json, freezes the in-game texts of New/Reworked lines
                                           (website/freeze_refs.rb). Review the diff and commit it yourself.
  python tools/release.py package 1.0.0 [--patch 1-3]   writes dist/Lekmod Scion 1.0.0.zip (with --patch: that topic
                                           patch's data, built by tools/dev/patch_layers.py; default 4 = the full game)
                                           from the committed state (git archive,
                                           with Lekmap Scion in its Maps folder) and prints the gh command that
                                           publishes it. Nothing is pushed or published here.

Options: --date YYYY-MM-DD (default: today).
"""
import argparse, datetime, json, os, re, subprocess, sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHANGELOG = os.path.join(REPO, "changelog.txt")
VERSIONS_JSON = os.path.join(REPO, "LekmodInstaller", "github_setup", "scion_versions.json")
# Copies downloaded while the mod was called Rosebranch (2026-10-18) check this file; keep it equal to VERSIONS_JSON.
LEGACY_VERSIONS_JSON = os.path.join(REPO, "LekmodInstaller", "github_setup", "rosebranch_versions.json")
VERSION_LUA = os.path.join(REPO, "LEKMOD", "Lua", "Utilities", "Lekmod_version.lua")
TEXTS = os.path.join(REPO, "LEKMOD", "Override", "CIV5Units_Mongol.xml")
# Lekmap Scion: the scripts players get (the DLL copies them into Assets/Maps/Lekmap Scion) and the map changelog.
MAP_LEAF = os.path.join(REPO, "LEKMOD", "Maps", "LekmapScion_FractalPangaea.lua")
MAP_CHANGELOG = os.path.join(REPO, "map", "CHANGELOG.txt")
# Files that are always modified locally (ui_check.bat sets a flag in it, see CLAUDE.md).
ALLOWED_DIRTY = {"LEKMOD/Lua/UI/FrontEnd.lua"}


def git(args, cwd=REPO):
    return subprocess.run(["git"] + args, cwd=cwd, capture_output=True, text=True, encoding="utf-8").stdout


def read(path):
    with open(path, "rb") as f:
        return f.read().decode("utf-8")


def write_like(path, text):
    """Writes text with the line endings the file had."""
    crlf = b"\r\n" in open(path, "rb").read()
    data = text.replace("\r\n", "\n")
    if crlf:
        data = data.replace("\n", "\r\n")
    with open(path, "wb") as f:
        f.write(data.encode("utf-8"))


def check(version):
    problems = []
    lua = read(VERSION_LUA)
    m = re.search(r'LOCAL_VERSION\s*=\s*"v?([0-9.]+)"', lua)
    if not m or m.group(1) != version:
        problems.append("Lekmod_version.lua LOCAL_VERSION is %s, not v%s" % (m.group(1) if m else "?", version))
    titles = set(re.findall(r"SCION v([0-9.]+)", read(TEXTS)))
    if titles != {version}:
        problems.append("menu/lobby texts name version(s) %s, not v%s" % (", ".join(sorted(titles)) or "none", version))
    versions = json.loads(read(VERSIONS_JSON))
    if "v" + version not in versions:
        problems.append("scion_versions.json has no entry v%s" % version)
    if read(LEGACY_VERSIONS_JSON) != read(VERSIONS_JSON):
        problems.append("rosebranch_versions.json differs from scion_versions.json (copy it over)")
    log = read(CHANGELOG)
    if not re.search(r"^## (UNRELEASED|%s)\b" % re.escape(version), log, re.M):
        problems.append("changelog.txt has neither an UNRELEASED block nor ## %s" % version)
    dirty = [l[3:] for l in git(["status", "--porcelain"]).splitlines() if l[3:] not in ALLOWED_DIRTY]
    if dirty:
        problems.append("mod repo has uncommitted changes: %s" % ", ".join(dirty[:8]))
    leaf = read(MAP_LEAF)
    if re.search(r"^_lek_mapgen_logs\s*=\s*true", leaf, re.M):
        problems.append("map: _lek_mapgen_logs = true in %s (switch logs off for a release)" % os.path.basename(MAP_LEAF))
    # the lobby name carries no version (user, 2026-11-29)
    if "Lekmap Scion[ENDCOLOR]" not in leaf:
        problems.append("map lobby name in %s is not plain Lekmap Scion" % os.path.basename(MAP_LEAF))
    if not read(MAP_CHANGELOG).startswith("# Lekmap Scion %s " % version):
        problems.append("map/CHANGELOG.txt heading is not Lekmap Scion %s" % version)
    # another mod's text keys as <Row> collide when that mod is installed and the game drops our whole text file
    # (2026-11-29: a tester's EUI defined TXT_KEY_EUI_BUILT_IN_X_CITIES; every Lekmod text showed as a raw key)
    foreign = sorted(set(re.findall(r'<Row Tag="(TXT_KEY_EUI_[A-Z0-9_]*)"', re.sub(r"<!--.*?-->", "", read(TEXTS), flags=re.S))))
    if foreign:
        problems.append("text rows with another mod's prefix (use Replace or drop them): %s" % ", ".join(foreign))
    # the website's Civilopedia pages for patches 1-3 come from snapshots (website/gen_civilopedia.rb)
    ruby = r"C:\Ruby34-x64\bin\ruby.exe" if os.path.exists(r"C:\Ruby34-x64\bin\ruby.exe") else "ruby"
    r = subprocess.run([ruby, os.path.join(REPO, "website", "gen_civilopedia.rb"), "--check"], cwd=REPO, capture_output=True, text=True)
    if r.returncode != 0:
        problems.append(r.stdout.strip() or "website/gen_civilopedia.rb --check failed")
    return problems


def prepare(version, date):
    log = read(CHANGELOG)
    m = re.search(r"^## UNRELEASED.*$", log, re.M)
    if not m:
        sys.exit("changelog.txt: no '## UNRELEASED' block")
    head = "## UNRELEASED (next version)\n\n\n## %s (%s)" % (version, date)
    write_like(CHANGELOG, log[:m.start()] + head + log[m.end():])
    # "- New/Reworked: TYPE" lines keep the in-game text this release ships ("  | text"); the release commit only
    # touches changelog.txt and the version files, so HEAD holds the release's game data
    ruby = r"C:\Ruby34-x64\bin\ruby.exe" if os.path.exists(r"C:\Ruby34-x64\bin\ruby.exe") else "ruby"
    subprocess.run([ruby, os.path.join(REPO, "website", "freeze_refs.rb"), version, "HEAD"], cwd=REPO, check=True)
    versions = json.loads(read(VERSIONS_JSON))
    entry = versions.setdefault("v" + version, {"changelog": "Lekmod Scion " + version})
    entry["release_date"] = date
    write_like(VERSIONS_JSON, json.dumps(versions, indent=2) + "\n")
    write_like(LEGACY_VERSIONS_JSON, json.dumps(versions, indent=2) + "\n")
    print("changelog.txt and scion_versions.json updated; review with git diff, then commit.")


def package(version, patch=4):
    dist = os.path.join(REPO, "dist")
    os.makedirs(dist, exist_ok=True)
    mod_name = "Lekmod Scion %s" % version
    mod_zip = os.path.join(dist, mod_name + ".zip")
    subprocess.run(["git", "archive", "--format=zip", "--prefix=%s/" % mod_name, "-o", mod_zip, "HEAD:LEKMOD"],
                   cwd=REPO, check=True)
    if patch < 4:
        # topic patch split (user, 2026-11-30): swap in the Override files of patch <patch> (later topics back to
        # v35.4, Defines.LEKMOD_PATCH_LEVEL for the DLL), built from the clean tree by tools/dev/patch_layers.py
        import tempfile, zipfile
        tmp = tempfile.mkdtemp(prefix="lekpatch")
        subprocess.run([sys.executable, os.path.join(REPO, "tools", "dev", "patch_layers.py"), "build", str(patch), tmp],
                       cwd=REPO, check=True)
        subprocess.run([sys.executable, os.path.join(REPO, "tools", "dev", "patch_verify.py"), str(patch), tmp],
                       cwd=REPO, check=True)
        swap = {"%s/Override/%s" % (mod_name, f): os.path.join(tmp, f) for f in ("CIV5Units.xml", "CIV5Units_Mongol.xml")}
        # main menu background = the patch's Thomas Cole painting, as on its website page (user, 2026-11-30);
        # the tree holds patch 4's (Desolation), patches/menu_background_patch<P>.dds the others
        swap["%s/Art/Lekmod (v 1)/UI/lekmod_menu_background.dds" % mod_name] = \
            os.path.join(REPO, "patches", "menu_background_patch%d.dds" % patch)
        new_zip = mod_zip + ".tmp"
        with zipfile.ZipFile(mod_zip) as zin, zipfile.ZipFile(new_zip, "w", zipfile.ZIP_DEFLATED) as zout:
            missing = set(swap) - set(zin.namelist())
            if missing:
                sys.exit("not in the zip, nothing to swap: %s" % ", ".join(sorted(missing)))
            for item in zin.infolist():
                data = open(swap[item.filename], "rb").read() if item.filename in swap else zin.read(item.filename)
                zout.writestr(item, data)
        os.replace(new_zip, mod_zip)
        print("patch %d data swapped in" % patch)
    print("%s  %.1f MB" % (mod_zip, os.path.getsize(mod_zip) / 1e6))
    mod_sha = git(["rev-parse", "HEAD"]).strip()
    print("\nTo publish (check the zip first; the commit must be pushed; this makes it public):")
    print('  gh release create v%s "%s" -R brunotho/Lekmod-Scion --target %s --title "%s" --notes "See the website changelog."'
          % (version, mod_zip, mod_sha, mod_name))
    print("The Website workflow then rebuilds the site with this release.")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("step", choices=["check", "prepare", "package"])
    ap.add_argument("version", help="e.g. 1.0.0")
    ap.add_argument("--date", default=datetime.date.today().isoformat())
    ap.add_argument("--patch", type=int, default=4, choices=[1, 2, 3, 4],
                    help="topic patch to package (1-3: later topics back to v35.4; 4 = the full game)")
    a = ap.parse_args()
    if not re.fullmatch(r"\d+\.\d+\.\d+", a.version):
        sys.exit("version must look like 1.0.0")
    if a.step == "prepare":
        prepare(a.version, a.date)
        return
    problems = check(a.version)
    for p in problems:
        print("- " + p)
    if a.step == "check":
        print("ok" if not problems else "%d problem(s)" % len(problems))
        sys.exit(1 if problems else 0)
    if problems:
        sys.exit("fix the problems above before packaging")
    package(a.version, a.patch)


if __name__ == "__main__":
    main()
