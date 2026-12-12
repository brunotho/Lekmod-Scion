"""List every type that belongs to the playable civs (v35.4 and now), for the patch split's layer 3.

Usage: python tools/dev/civ_items.py            one block per civ: civ, leaders, traits, unique units/buildings/
                                                improvements, and the buildings/units/promotions their traits name
Unique items are listed with their base class; a later step splits off values they share with the base item.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb, patch_layers as pl

o = xmldb.load(xmldb.read_rev(xmldb.V354, pl.UNITS))
n = xmldb.load(xmldb.read_file(pl.UNITS))
DBS = (o, n)


def rows(t):
    return [r for db in DBS for r in db.get(t, [])]


def civ_items(civ):
    out = {civ}
    leaders = {r["LeaderheadType"] for r in rows("Civilization_Leaders") if r.get("CivilizationType") == civ}
    out |= leaders
    traits = {r["TraitType"] for r in rows("Leader_Traits") if r.get("LeaderType") in leaders}
    out |= traits
    for r in rows("Civilization_UnitClassOverrides"):
        if r.get("CivilizationType") == civ and r.get("UnitType"):
            out.add(r["UnitType"])
    for r in rows("Civilization_BuildingClassOverrides"):
        if r.get("CivilizationType") == civ and r.get("BuildingType"):
            out.add(r["BuildingType"])
    for r in rows("Improvements"):
        if r.get("CivilizationType") == civ or r.get("SpecificCivRequired") == civ:
            out.add(r["Type"])
    for r in rows("Buildings"):
        if r.get("RequiredCivilization") == civ:
            out.add(r["Type"])
    for r in rows("Builds"):  # the builds that make the civ's unique improvements
        if r.get("ImprovementType") in out:
            out.add(r["Type"])
    # types a trait row names (free buildings, dummy buildings, free units, promotions); a building everyone can
    # build (the default of its class, buildable, no RequiredCivilization: e.g. Georgia's trait names the faith buildings)
    # is not the civ's (2026-12-12: those reverted with patch 3 although Georgia is unchanged)
    buildable = {r["Type"] for r in rows("Buildings") if int(r.get("Cost") or -1) > 0 or int(r.get("FaithCost") or 0) > 0}
    shared = {r.get("DefaultBuilding") for r in rows("BuildingClasses")} & buildable
    civonly = {r["Type"] for r in rows("Buildings") if r.get("RequiredCivilization")}
    for db in DBS:
        for t, rs in db.items():
            for r in rs:
                if (r.get("Type") in traits) or (r.get("TraitType") in traits):
                    for k, v in r.items():
                        if v.startswith(("BUILDING_", "UNIT_")) and k not in ("Type",):
                            if v in shared and v not in civonly:
                                continue
                            out.add(v)
    return out


if __name__ == "__main__":
    civs = sorted({r["Type"] for r in n["Civilizations"] if r.get("Playable") in ("true", "1")})
    for c in civs:
        print("# ---- %s" % c)
        for t in sorted(civ_items(c)):
            print(t)
