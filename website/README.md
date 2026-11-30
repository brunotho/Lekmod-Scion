# Lekmod Scion website

A static site (plain HTML, CSS, a little JavaScript) built by a Ruby script with ERB templates and published on GitHub Pages. No server, no database, no gems: only Ruby's standard library.

## Pages and where their content comes from

| Page | Source |
|---|---|
| Changelog, one page per topic patch (`patch-1.html` ... `patch-4.html`; `index.html` = the newest released patch, else patch 1) | `changelog.txt` (each card's `Patch: N` line) and `data/patches.txt` (version, release date, title and the intro paragraph of each patch; it replaced the Essentials page, user 2026-11-30) |
| Map changelog | `map/CHANGELOG.txt`, shown as the last section ("Map") of the patch 1 page (the map ships with patch 1) |
| Civilopedia (`civilopedia.html`) | the mod's Override files: Policies (`lib/policy_trees.rb`), Civilizations (`lib/civs.rb`), Religious beliefs (`lib/beliefs.rb`); the full game |
| Installation (`install.html`) | `templates/install.html.erb` (written by hand) |
| Credits (`credits.html`) | `templates/credits.html.erb` |
| History (`history.html`) | all cards of every patch with the old comparison: From/To versions, topic filters and search (user, 2026-11-30; kept in the URL) |
| `civs.html`, `policies.html`, `map.html` | small redirect pages to their new place (old links keep working) |
| Known issues (`bugs.html`) | switched off (2026-10-18); `data/known_issues.txt` and `templates/bugs.html.erb` stay |

Layout (user, 2026-11-30, after lesswrong.com): page links in the header, a search icon that opens a search field for the
current page (`?q=` in the URL, `/` opens it), and a sidebar with the page's sections and subsections; the entry in view
is marked on the sidebar's line and the current section's subsections are shown.

## Build and preview locally

```
ruby website/build.rb --preview
python -m http.server -d website/_site 8000
```
Then open http://localhost:8000. `--preview` also shows the `## UNRELEASED` block; the public build shows released versions only.

Tests (also check that `changelog.txt` stays readable for the site): `ruby website/test/changelog_test.rb`

## How the changelog page works

- Each `## <version> (<date>)` block in `changelog.txt` is a release; the items of all public blocks are merged into cards (same `TYPE_KEY` or name), and each patch page shows the cards whose `Patch:` line names it.
- One `date:` per patch in `data/patches.txt`: before that day (by the build date) the page shows "Planned for <date>" and a greyed download, from that day on "Released <date>" and a link to the GitHub release `v<version>`; no date = "release date to be announced". Publishing a release rebuilds the site, so the switch happens with the release.
- Sections are the item's first tag, in the order of the tag list in the changelog header; the search field filters cards by name and text.
- Inside a section, cards are alphabetical unless `SECTION_LAYOUT` in `build.rb` gives an order (and optional subsection headings): World Congress, Tourism, Policies, Tiles and Resources. Items with a `Weight: minor` line come last under "Minor changes". `(NEW)` after an item's name shows as a badge.
- Collection cards (`Collects:` line) repeat lines from other cards for an overview; each line starts with `{Source Card}`, shown in grey. The tests check every copy against its source.
- Developer lines (`Note`, `DLL`, `Dev`) and items with only such lines are never shown.
- Policy cards (a card named like a policy branch, e.g. TRADITION) show the branch's tree on the right: `lib/policy_trees.rb` reads positions (`GridX`/`GridY`), prerequisites and the current texts from the Override files; `policy_tree_html` in `build.rb` draws it, and `site.js` shows a policy's text in the panel below the tree on hover, focus or tap. Ideologies show their tenets by tier. Long words get a soft hyphen from `PT_BREAKS`.
- `  - item` lines under a changelog line become sub-bullets.

## Download buttons

The "Download mod/map" buttons and the links on the Installation page point at the repos' latest release page. When the page loads, `site.js` asks the GitHub API (`/repos/<repo>/releases/latest`) for the release's `.zip` and points the link straight at it, so one click downloads it. If the API can't be reached (or its hourly limit of 60 requests per visitor is used up), the link stays on the release page. Each release must have exactly one `.zip` asset.

## Publishing

`.github/workflows/website.yml` builds and publishes the site when a GitHub Release is published, or by hand (Actions > Website > Run workflow). One-time setup: repo Settings > Pages > Source = "GitHub Actions". Releases themselves: `python tools/release.py check|prepare|package <version>`.
