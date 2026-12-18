---
name: release
description: Release the next build of the current topic patch (e.g. 0.2.11 -> 0.2.12) - rebuild the DLL if C++ changed, bump the version, check, package and inspect the zip, push dev and main, publish the GitHub release, keep only the previous build, check the website. Only when the user types /release.
disable-model-invocation: true
argument-hint: "[version]  (default: the next build number of the current patch)"
---

# /release: the full release run (user, 2026-12-18)

Typing `/release` is the user's go-ahead for the whole run, **including pushing `dev` + `main` and publishing the GitHub release**. Don't ask again for those. Stop and ask only when a step fails or looks wrong (a failing check, a zip that doesn't match, a dirty tree with unexpected files, the game running when the DLL must be installed).

Work in `C:\Users\bbruno\civ-tools\lek`, branch `dev`. CLAUDE.md §0b.2 and §9 "Topic patches" are the reference; this file is the order of steps.

## 0. Before
- `git status -sb`: only `LEKMOD/Lua/UI/FrontEnd.lua` may be modified (its local `LEKMOD_UI_CHECK_DONE = true`; never commit it, never `git commit -a`). Anything else uncommitted: ask.
- Find the current patch and version: the released patch in `website/data/patches.txt` (the block whose `date:` is today or earlier and is highest), its `version:`. New version = `$ARGUMENTS` if given, otherwise the last number + 1 (0.2.11 -> 0.2.12). Old = the current `version:`.
- **A new topic patch** (0.2.x -> 0.3.0: its own changelog page, menu picture, patches.txt date, maybe the History question in CLAUDE.md §0b.2) is not covered here: say so and ask.
- `ruby website/test/changelog_test.rb` (Ruby at `/c/Ruby34-x64/bin/ruby.exe`) must pass.

## 1. DLL (only when C++ changed)
- C++ changed if `git log -1 --format=%ct -- LEKMOD_DLL` is newer than `git log -1 --format=%ct -- LEKMOD/CvGameCore_Expansion2.dll`.
- If so: build (CLAUDE.md §5, background, check "0 error(s)"); the game must be closed (`tasklist | grep -i civ`; if it runs, ask the user to close it, never kill it); back up `LEKMOD/CvGameCore_Expansion2.dll` to `civ-tools\dll_backup\CvGameCore_Expansion2_<date>_before_<version>.dll`; copy the build output in, compare md5; commit "Rebuild CvGameCore_Expansion2.dll".

## 2. Bump (one commit "Release <new>")
Old -> new in exactly these places (count the hits; a different count = stop):
- `LEKMOD/Lua/Utilities/Lekmod_version.lua` `LOCAL_VERSION = "v<new>"` (1)
- `LEKMOD/Override/CIV5Units_Mongol.xml` `LEKMOD SCION v<new>` (4)
- `LekmodInstaller/github_setup/scion_versions.json` and `rosebranch_versions.json` (kept equal): key `"v<new>"`, `release_date` today, `"Lekmod Scion <new>"` (1 each)
- `changelog.txt`: the heading `## <old> (<date>)` -> `## <new> (<today>)` (1; the UNRELEASED block above it stays empty)
- `map/CHANGELOG.txt`: `# Lekmap Scion <new> (` (1)
- `website/data/patches.txt`: `version: <new>`, `previous: <old>` (in the current patch's block)
- `website/templates/install.html.erb`: `Lekmod Scion <new>` (2)
Keep each file's line endings (Python byte I/O, see CLAUDE.md §4). Then `ruby website/gen_civilopedia.rb` and commit all of it (stage paths explicitly).

## 3. Frozen texts
Drop every changelog line starting with `  | `, run `ruby website/freeze_refs.rb <new> HEAD`. If `changelog.txt` differs from HEAD afterwards, commit "Freeze changelog texts for <new>"; otherwise nothing to commit. Rerun the changelog test.

## 4. Check and package
- `python tools/release.py check <new>` must print ok.
- `python tools/release.py package <new> --patch <P>` -> `dist/Lekmod Scion <new>.zip`.
- Look inside the zip (Python `zipfile`): `LEKMOD_PATCH_LEVEL` value = P (last one in `Override/CIV5Units.xml`); `Art/Lekmod (v 1)/UI/lekmod_menu_background.dds` md5 = `patches/menu_background_patch<P>.dds`; DLL md5 = `LEKMOD/CvGameCore_Expansion2.dll`; `LEKMOD SCION v<new>` 4 times in the texts; two or three texts changed since the last release are in it (from `git log <old tag>..HEAD`).

## 5. Push and publish
- `git push origin dev dev:main` (never to `upstream`).
- The `gh release create ...` line that `package` printed, plus `--latest` (target = the release commit's sha, never `main`).
- Keep the previous build, delete the one before it: `gh release list -R brunotho/Lekmod-Scion`, then `gh release delete v<older> --cleanup-tag -y -R brunotho/Lekmod-Scion` for anything older than `<old>`.
- The release starts the Website workflow: `gh run list -R brunotho/Lekmod-Scion -w website.yml -L 1`, `gh run watch <id> --exit-status`. Then `curl` the live `index.html` (shows `<new>`) and `history.html` (offers `data-tag="v<old>"`).

## 6. After
- CLAUDE.md §9 "Current state": released version, tag target, DLL md5, previous build kept; commit and push it (`git push origin dev dev:main`).
- Optional, if the user tests from the test install in `Assets\DLC`: it already matches dev except the version number; say so rather than rebuilding it.
- Report in a few lines: version, what was in it (commit titles since the last release, grouped), DLL rebuilt or not, links (release page, website).
