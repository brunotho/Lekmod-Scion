"""Machine-independent paths for the dev scripts (Windows PC, Mac, cloud).

Every path has an environment variable override; otherwise the Windows
default is used when it exists, and else a folder next to the repo:

  REPO      the repo root (from this file's location)
  CACHE     the game's cache DB folder (Civ5DebugDatabase.db, Localization-Merged.db)
            env CIV5_CACHE, else ~/Documents/My Games/.../cache, else <repo>/../civ5_cache
  ASSETS    the game's Assets folder (base texts, base UI, icons)
            env CIV5_ASSETS, else the Steam install, else <repo>/../civ5_assets
  TEXCONV   texconv.exe (Windows only), env TEXCONV, else <repo>/../texconv.exe

On a machine without the game, <repo>/../civ5_cache and <repo>/../civ5_assets
hold copies taken from the Windows PC (snapshots: they don't follow later changes).
"""
import os

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PARENT = os.path.dirname(REPO)


def _pick(env, *candidates):
    v = os.environ.get(env)
    if v:
        return v
    for c in candidates:
        if os.path.exists(c):
            return c
    return candidates[-1]


CACHE = _pick("CIV5_CACHE",
              os.path.expanduser("~/Documents/My Games/Sid Meier's Civilization 5/cache"),
              os.path.join(PARENT, "civ5_cache"))
ASSETS = _pick("CIV5_ASSETS",
               "C:/Program Files (x86)/Steam/steamapps/common/Sid Meier's Civilization V/Assets",
               os.path.join(PARENT, "civ5_assets"))
TEXCONV = os.environ.get("TEXCONV") or os.path.join(PARENT, "texconv.exe")


def repo(*parts):
    return os.path.join(REPO, *parts)


def cache_db(name="Civ5DebugDatabase.db"):
    p = os.path.join(CACHE, name)
    if not os.path.exists(p):
        raise SystemExit("game DB not found: %s (set CIV5_CACHE, or copy the cache files there)" % p)
    return p
