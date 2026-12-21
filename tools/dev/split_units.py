"""Assign every unit change since v35.4 to a topic patch and write patches/layer2_units.txt, layer3_units.txt
(and layer4_units.txt). Generated files: rerun after unit changes; edit the rules here, not the output.

Rules (user's patch plan, 2026-11-30):
- Strategic resource needs (Unit_ResourceQuantityRequirements): patch 3.
- Naval units: patch 2 (naval rework). Land and air units: patch 3 ("all other unit changes").
- Free promotions follow the unit, except promotions a patch-2 card rolled out to many units (ROLLOUT_2).
- Modern-era-and-later costs from the late-game cost card: patch 1 (kept); units with their own hand-made cost
  (OWN_COST) get it with the unit's own patch; before that they cost what the era rule gives (user, 2026-11-30):
  v35.4 Cost +3% (Modern) / +5% (Atomic, Information), snapped like the New Specs 19 block. Those costs go to
  patches/units_patch<P>.xml, which patch_layers.py appends to the patch build.
- Unique units (civ items) are patch 3, except values they share with their base unit's change (same column
  changed on the base unit): those follow the base unit. The base unit is the class's default unit, or the
  v35.4 class's when the unique became a class of its own (the Ship of the Line). An upgrade path that changed
  to the same target as the base unit's follows the base unit too (user, 2026-12-21: in patch 2 the Longship
  went on upgrading to the Caravel and the unique Caravels to the Ironclad).
- TOPIC overrides single units (Great People, trade units, religious units ...).
- New or removed units are listed whole; changed units value by value. Each unit's texts revert with the
  lowest later patch that changes it (TEXT:).
Usage: python tools/dev/split_units.py [--dry]
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb, patch_layers as pl, unit_changes as uc, civ_items as ci

ROLLOUT_2 = {"PROMOTION_SWIFT_TRANSPORT", "PROMOTION_DOCKED", "PROMOTION_BLIND_SPOT", "PROMOTION_MINIMUM_RANGE",
             "PROMOTION_MARAUDER", "PROMOTION_AMPHIBIOUS", "PROMOTION_AMPHIBIOUS_1", "PROMOTION_AMPHIBIOUS_2",
             "PROMOTION_SITTING_DUCKS", "PROMOTION_PARTIAL_HEAL_IF_DESTROY_ENEMY", "PROMOTION_EXTRA_SIGHT_I",
             "PROMOTION_COASTAL_RAIDER_1", "PROMOTION_DEFENSIVE_EMBARKATION",
             "PROMOTION_SMALL_CITY_PENALTY", "PROMOTION_BOARDING_PARTY_1", "PROMOTION_OCEAN_IMPASSABLE"}
OWN_COST = {"UNIT_BATTLESHIP", "UNIT_MISSILE_CRUISER", "UNIT_MODERN_ARMOR", "UNIT_STEALTH_BOMBER",
            "UNIT_NUCLEAR_MISSILE", "UNIT_MECH", "UNIT_SS_BOOSTER", "UNIT_SS_COCKPIT", "UNIT_SS_ENGINE",
            "UNIT_SS_STASIS_CHAMBER", "UNIT_VIETNAM_INFANTRY", "UNIT_YUGO_M84"}
ERA_COST = {"ERA_MODERN": 1.03, "ERA_POSTMODERN": 1.05, "ERA_FUTURE": 1.05}
TOPIC = {"UNIT_HANDAXE": 1, "UNIT_PROPHET": 1, "UNIT_WRITER": 1, "UNIT_ARTIST": 1, "UNIT_MUSICIAN": 1,
         "UNIT_GREAT_ADMIRAL": 2, "UNIT_CARAVAN": 2, "UNIT_CARGO_SHIP": 2, "UNIT_SKIFF": 2,
         "UNIT_MARINE": 2, "UNIT_EXPEDITIONARY_FORCE": 2,
         "UNIT_MISSIONARY": 4, "UNIT_INQUISITOR": 4}
LATE_ERAS = {"ERA_MODERN", "ERA_POSTMODERN", "ERA_FUTURE"}


def snap_quick(q):
    """New Specs 19: nearest 5 (10 from 1000), or nearest 50 (100 from 1000) when that is at most 10 away."""
    step, big = (10, 100) if q >= 1000 else (5, 50)
    r, b = int(step * round(q / step + 1e-9)), int(big * round(q / big + 1e-9))
    return b if abs(b - q) <= 10 else r


def rule_cost(ty, o, n, tech_era, class_default):
    """standard Cost the era rule gives a unit: v35.4 Cost x era factor, snapped on quick (Cost x 67 / 100)."""
    nu = {r["Type"]: r for r in n["Units"]}
    row = nu[ty]
    era = tech_era.get(row.get("PrereqTech"))
    if era not in ERA_COST:
        era = tech_era.get(nu.get(class_default.get(row.get("Class")), {}).get("PrereqTech"))
    old = int([r for r in o["Units"] if r["Type"] == ty][0]["Cost"])
    q = snap_quick(int(round(old * ERA_COST[era])) * 67 // 100)
    c = 1
    while c * 67 // 100 < q:
        c += 1
    return c


def main():
    o = xmldb.load(xmldb.read_rev(xmldb.V354, pl.UNITS))
    n = xmldb.load(xmldb.read_file(pl.UNITS))
    tech_era = {r["Type"]: r.get("Era") for r in n["Technologies"]}
    class_default = {r["Type"]: r.get("DefaultUnit") for r in n["UnitClasses"]}
    civs = sorted({r["Type"] for r in n["Civilizations"] if r.get("Playable") in ("true", "1")})
    uniques = set()
    for c in civs:
        uniques |= {t for t in ci.civ_items(c) if t.startswith("UNIT_")}
    ch = uc.unit_changes()

    def main_layer(ty, d):
        if ty in TOPIC:
            return TOPIC[ty]
        if ty in uniques:
            return 3
        return 2 if d["domain"] == "DOMAIN_SEA" else 3

    old_class = {r["Type"]: r.get("Class") for r in o["Units"]}

    def base_of(ty, d):
        b = class_default.get(d["class"])
        if not b or b == ty:
            b = class_default.get(old_class.get(ty))
        return b if b and b != ty and b in ch else None

    def upgrades(db, ty):
        return sorted(r["UnitClassType"] for r in db["Unit_ClassUpgrades"] if r.get("UnitType") == ty)

    def col_layer(ty, d, c):
        if c in ("Cost", "FaithCost"):
            if ty in OWN_COST:
                return main_layer(ty, d)
            if tech_era.get(d["row"].get("PrereqTech")) in LATE_ERAS:
                return 1
        if ty in uniques and ty not in TOPIC:
            b = base_of(ty, d)
            if b and c in ch[b]["cols"]:
                return col_layer(b, ch[b], c)
            return 3
        return main_layer(ty, d)

    out = {2: [], 3: [], 4: []}
    era_cost = {}  # patch -> [(unit, standard Cost by the era rule)]
    for ty, d in sorted(ch.items()):
        lays = []
        if d["new"] or d["gone"]:
            L = main_layer(ty, d)
            if L > 1:
                out[L].append("%s   # %s unit" % (ty, "new" if d["new"] else "removed"))
            continue
        for c in sorted(d["cols"]):
            L = col_layer(ty, d, c)
            if c == "Cost" and ty in OWN_COST:
                for P in range(1, L):
                    era_cost.setdefault(P, []).append((ty, rule_cost(ty, o, n, tech_era, class_default)))
            lays.append(L)
            if L > 1:
                out[L].append("%s.%s" % (ty, c))
        for t, (rem, add) in sorted(d["tables"].items()):
            if t == "Unit_ResourceQuantityRequirements":
                lays.append(3)
                out[3].append("%s@%s" % (ty, t))
            elif t == "Unit_FreePromotions":
                for r in rem + add:
                    p = r["PromotionType"]
                    rollout = p in ROLLOUT_2 and (p != "PROMOTION_SMALL_CITY_PENALTY" or d["domain"] == "DOMAIN_SEA")
                    L = 2 if rollout else main_layer(ty, d)
                    lays.append(L)
                    if L > 1:
                        out[L].append("%s@%s=%s" % (ty, t, p))
            else:
                L = main_layer(ty, d)
                b = base_of(ty, d) if ty in uniques and ty not in TOPIC else None
                if t == "Unit_ClassUpgrades" and b and "Unit_ClassUpgrades" in ch[b]["tables"] \
                        and upgrades(n, ty) == upgrades(n, b):
                    L = main_layer(b, ch[b])
                lays.append(L)
                if L > 1:
                    out[L].append("%s@%s" % (ty, t))
        later = [L for L in lays if L > 1]
        if later:
            row = d["row"]
            for k in ("Help", "Strategy"):
                if row.get(k):
                    out[min(later)].append("TEXT:%s" % row[k])
    for P in (1, 2, 3):
        path = os.path.join(pl.LAYER_DIR, "units_patch%d.xml" % P)
        body = "<!-- GENERATED by tools/dev/split_units.py: era-rule costs of hand-costed units on patch %d -->\n" % P
        body += "\t<Units>\n" + "".join('\t\t<Update>\n\t\t\t<Where Type="%s"/>\n\t\t\t<Set Cost="%d"/>\n\t\t</Update>\n'
                                       % u for u in sorted(era_cost.get(P, []))) + "\t</Units>\n"
        if "--dry" in sys.argv:
            print("== patch %d era costs: %s" % (P, era_cost.get(P, [])))
        elif era_cost.get(P):
            open(path, "w", encoding="utf-8", newline="\n").write(body)
            print("units_patch%d.xml: %d units" % (P, len(era_cost[P])))
        elif os.path.exists(path):
            os.remove(path)
    for L in (2, 3, 4):
        body = "# GENERATED by tools/dev/split_units.py: unit changes of patch %d. Don't edit; change the rules there.\n" % L
        body += "\n".join(dict.fromkeys(out[L])) + "\n"
        if "--dry" in sys.argv:
            print("== layer %d: %d entries" % (L, len(out[L])))
        else:
            open(os.path.join(pl.LAYER_DIR, "layer%d_units.txt" % L), "w", encoding="utf-8", newline="\n").write(body)
            print("layer%d_units.txt: %d entries" % (L, len(out[L])))


if __name__ == "__main__":
    main()
