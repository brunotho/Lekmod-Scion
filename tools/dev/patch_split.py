"""Sort every changelog card into one of the four topic patches (user plan 2026-11-30).

Usage: python tools/dev/patch_split.py [--md]
Prints each patch with its cards; cards marked "?" need the user's decision.
Patch 1: map, UI/QoL, tooltips, bugfixes, win conditions, ideologies, aesthetics, tourism, Congress,
         world wonders, Oxford, tech/production costs, City-States, spies, National Epic.
Patch 2: coastal gameplay, promotions, tile yields, coastal pantheons, Great Admiral/Drydock.
Patch 3: civs, strategic resources, other units, space victory, Bomb Shelter, no strategic trading, start at war.
Patch 4: rest of the policy trees, religion, other buildings, city strength and healing.
"""
import re, sys
sys.path.insert(0, __file__.rsplit("\\", 1)[0].rsplit("/", 1)[0])
import changelog_cards as c

SECTION = {
    "tourism": 1, "world congress": 1, "espionage": 1, "world wonders": 1, "ui": 1, "bugfix": 1,
    "city-states": 1, "promotions": 2, "civs": 3, "religion": 4, "policies": 4, "units": 3,
    "buildings": 4, "game mechanics": 1, "diplomacy and trade": 1, "tiles and resources": 2,
}

# title prefix -> (patch, note); "?" in the note = needs a decision
OVERRIDE = {
    # religion
    "MANDATE OF GOD": (1, "named for patch 1"),
    "PENDING BELIEF PICK": (1, "QoL, same rule as the policy pick"),
    "OCEAN'S BOUNTY": (2, "coastal pantheon"),
    "SEAFOOD RITUALS": (2, "coastal pantheon"),
    "SONGS OF THE LEVIATHAN": (2, "coastal pantheon"),
    "THE TIDE'S CALLING": (2, "coastal pantheon"),
    "SALT AND STARS": (2, "? pantheon on Salt: a tile-yield resource, not coastal"),
    "MANGROVE MYSTERIES": (2, "? marsh/mangrove: coastal?"),
    "TEARS OF THE GODS": (2, "? natural wonders pantheon: tile yields"),
    "REMOVED BELIEFS": (4, "? includes God of the Sea (coastal, patch 2)"),
    "PANTHEON TEXTS": (4, ""),
    "HOUSES OF WORSHIP": (4, "? Reformation belief built on the generic Great Work houses"),
    # policies
    "AESTHETICS": (1, ""), "AUTOCRACY": (1, ""), "FREEDOM": (1, ""), "ORDER": (1, ""),
    "POLICY TEXTS": (1, "tooltip style"), "IDEOLOGY TENETS AND POLICY COSTS": (1, ""),
    "PENDING POLICY PICK": (1, "QoL"), "PENDING FREE TECHNOLOGY": (1, "QoL"),
    "TOURISM IN POLICIES": (1, ""), "IDEOLOGY TENET LIST": (1, ""),
    "EXPANSIONISM": (2, "replaces Exploration"),
    "POLICY RESOURCES": (3, "strategic resources"),
    "LIBERTY": (4, "? not named in the plan; patch 4 with the other trees?"),
    # units
    "NAVAL REWORK": (2, ""), "ROWBOAT": (2, ""), "GREAT ADMIRAL AND DRYDOCK": (2, ""),
    "CARAVAN AND CARGO SHIP": (2, ""),
    "MARINES AND EXPEDITIONARY FORCE": (2, "? naval landing units: coastal or other units?"),
    "GREAT GENERAL AND CITADEL": (3, "? tagged naval (Citadel vs ships)"),
    "NELAYAN": (3, "civ unit (Brunei)"),
    "GREAT PROPHETS": (1, "prophets destroyed on capture"),
    "GREAT WRITER, ARTIST AND MUSICIAN": (1, "tourism"),
    "GREAT MUSICIAN FESTIVAL": (1, "? Great Musician improvement: tourism?"),
    "HAND-AXE": (3, "? ruin unit: goes with the ruins overhaul"),
    "GREAT MERCHANT: CUSTOMS HOUSE": (2, "? tile yield"),
    "LATE-GAME UNIT COSTS": (1, "? production costs (patch 1) or other unit changes (patch 3)"),
    "SPACESHIP PARTS": (3, "space victory"),
    # buildings
    "SEAPORT": (2, ""), "LIGHTHOUSE": (2, ""),
    "HOTEL": (1, "tourism"), "GREAT WORK BUILDINGS": (1, "tourism"), "NATIONAL EPIC": (1, ""),
    "CARAVANSARY": (3, "Horses: strategic"), "IRONWORKS": (3, "Iron: strategic"),
    "URANIUM MAPPING PROJECT": (3, "strategic"), "INDUSTRIAL BUILDINGS": (3, "refinery, recycling, spaceship factory"),
    "APOLLO PROGRAM": (3, "space victory"),
    "CANAL PROJECT": (2, "? naval: coastal patch, or with the world wonders?"),
    "BUILDING COSTS AND MAINTENANCE": (4, "? Bomb Shelter part belongs to patch 3"),
    "GEM CUTTER": (2, "? resource building: tile yields?"),
    "RESOURCE BUILDINGS": (2, "? Salt/Mint/Forge: tile yields, or patch 4 buildings?"),
    "EAST INDIA COMPANY": (4, "? national wonder (only National Epic is named)"),
    "AIRPORT": (4, ""),
    "TEMPLE AND SHRINE": (4, ""),
    # game mechanics
    "CIRCUMNAVIGATION": (2, ""), "NAVAL ZONE OF CONTROL": (2, ""), "EMBARKED UNIT DEFENSE": (2, ""),
    "RANGED DEFENSE OF SHIPS": (2, ""), "PONTOON BRIDGES": (2, "? coastal/naval or movement"),
    "START AT WAR": (3, ""), "CITY STRENGTH": (4, ""), "CITY HEALING": (4, ""),
    "BUILDING PURCHASE COSTS": (4, ""), "GARRISON YIELDS FROM BUILDINGS": (4, "? policies/buildings"),
    "GREAT GENERALS": (3, "? unit change"),
    "TILE PURCHASE DISCOUNTS": (1, "? mechanic"),
    "BARBARIAN ENCAMPMENTS": (1, "? mechanic"),
    "BARBARIAN KILL BONUSES": (1, "? mechanic (also limits Honor/Zealot kill yields)"),
    "PUPPET CITIES": (1, "? mechanic"),
    "ANCIENT RUINS OVERHAUL": (1, "? not named in the plan"),
    "TECH TREE CHANGES": (1, "? tech changes; moves the Trebuchet and others (units, patch 3)"),
    # diplomacy and trade
    "TRADE ROUTE RIVER BONUS": (2, "coastal trade"),
    "STRATEGIC RESOURCE TRADING": (3, ""),
    "TRADING AT WAR": (3, "? goes with Start at War"),
    # tiles
    "STRATEGIC RESOURCES: OVERVIEW": (3, ""), "STRATEGIC RESOURCE NODE SIZES": (3, ""),
    "FORTS AND DEFENSIVE UNIQUE IMPROVEMENTS": (4, "? defense (with city strength) or tiles"),
    "MERCANTILE CITY-STATE LUXURIES": (1, ""), "CITY-STATE IMPROVEMENTS": (1, ""),
    "TRADING POST": (2, ""), "ACADEMY": (2, ""),
}


def classify():
    L, _ = c.load()
    out = {1: [], 2: [], 3: [], 4: []}
    for s, e, t, tags in c.items(L):
        if not tags:
            continue
        body = L[s + 2:e]
        player = [x for x in body if x.strip() and not re.match(
            r"^(- (Note|DLL|Dev):|Tags:|Subsection:|Weight:|Collects:|\s)", x)]
        if not player:
            continue  # dev-only card, not shown to players
        name = re.sub(r"\s*\(.*$", "", t).strip()
        hit = next((v for k, v in OVERRIDE.items() if name.startswith(k)), None)
        p, note = hit if hit else (SECTION.get(tags[0], 4), "")
        out[p].append((tags[0], name, note))
    return out


if __name__ == "__main__":
    out = classify()
    for p in (1, 2, 3, 4):
        print("\n=== Patch %d (%d cards, %d to decide)" % (p, len(out[p]), sum("?" in n for _, _, n in out[p])))
        for sec, name, note in sorted(out[p]):
            print("  %-20s %s%s" % (sec, name, ("  -- " + note) if note else ""))
