"""Per-patch tooltips for items split between patches (generated from the current texts; rerun after editing them).

Writes patches/texts_patch<P>.xml (Replace rows, appended by patch_layers.py build <P> only):
- patch 3: unique Castles and Walls lose the patch-4 lines (healing, adjacent damage, Hill/Mountain strength; the
  v35.4 Walls give +5 City Strength and +50 HP); unique Mints/Forges lose the patch-4 Mountain yield line.
- patch 2: the Cothon: the patch-2 Lighthouse effects with its v35.4 bonus (+1 Food, +1 Production).
- patches 1-2: Royal Library and Dance Hall with their v35.4 effects in the one slot type.
- patches 1-2: the Hubble Space Telescope without the +15 XP for Spaceship Parts (patch 3, with military parts).
- patches 1-2: Synthetic Industry and Atomic Program with their smaller resource amounts; patch 1: Beachhead's Amphibious.
Usage: python tools/dev/split_texts.py
"""
import os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xmldb, patch_layers as pl

WALLS_NEW = ("Makes the city harder to capture: more Defense and Hit Points, faster healing, and damage to enemy units "
             "next to the city.[NEWLINE]Strongest on a Hill or next to a Mountain.")
WALLS_V354 = "+5 [ICON_STRENGTH] City Strength and +50 City Hit Points."
CASTLE_NEW = "[NEWLINE]The city heals 20 HP per turn.[NEWLINE]+3 [ICON_STRENGTH] City Strength next to a Mountain."
MOUNTAIN_LINE = re.compile(r"\[NEWLINE\]Mountains worked by this city yield \+\d \[ICON_\w+\] \w+ \(not Natural Wonders\)\.")


def main():
    n = xmldb.load(xmldb.read_file(pl.UNITS))
    texts = {r["Tag"]: r.get("Text", "") for r in xmldb.load(xmldb.read_file(pl.TEXTS))["Language_en_US"]}
    helps = {r["Type"]: r.get("Help") for r in n["Buildings"]}
    out = {1: {}, 2: {}, 3: {}}

    def put(p, b, fn):
        tag = helps[b]
        new = fn(texts[tag])
        if new == texts[tag]:
            raise SystemExit("%s: transform changed nothing (text edited? adjust split_texts.py)" % b)
        out[p][tag] = new

    for b in ("BUILDING_GEORGIA_TSIKHE", "BUILDING_LIONS_GATE", "BUILDING_ROVA"):
        put(3, b, lambda s: s.replace(WALLS_NEW, WALLS_V354))
    for b in ("BUILDING_MURUS_GALLICUS", "BUILDING_WALLS_OF_BABYLON"):  # their own Defense is 1 over the Walls'
        put(3, b, lambda s: s.replace(WALLS_NEW, WALLS_V354).replace("+5 Defense (instead of +4)", "+6 Defense (instead of +5)"))
    for b in ("BUILDING_ALCAZABA", "BUILDING_MUGHAL_FORT", "BUILDING_TUNISIA_CASTLE"):
        put(3, b, lambda s: s.replace(CASTLE_NEW, ""))
    for b in ("BUILDING_BLAST_FURNACE", "BUILDING_CZECHIA_MINT", "BUILDING_SILVERSMITH"):
        put(3, b, lambda s: MOUNTAIN_LINE.sub("", s))
    put(2, "BUILDING_COTHON", lambda s: s.replace(" Costs less. Can also be built in a city next to a lake.", "")
        .replace("[NEWLINE][NEWLINE]In addition:[NEWLINE]",
                 "[NEWLINE][NEWLINE]In addition:[NEWLINE]+1 [ICON_FOOD] Food and +1 [ICON_PRODUCTION] Production.[NEWLINE]"))
    # patches 1-2: Assyria and Cuba are patch 3, but patch 1's one great work slot type reaches them (user, 2026-12-12)
    for p in (1, 2):
        put(p, "BUILDING_ROYAL_LIBRARY", lambda s: s.replace(
            "Your first Royal Library comes with a free Great Work of Writing in its slot.",
            "Your first Royal Library comes with a free Great Work of Writing in its slot."
            "[NEWLINE]Its Great Work slot filled: units trained in this city start with +15 XP."))
        put(p, "BUILDING_DANCE_HALL", lambda s: s.replace(
            "+3 [ICON_CULTURE] Culture (instead of +2).[NEWLINE]Its Great Work slot filled: +20% [ICON_TOURISM] Tourism "
            "in this city.[NEWLINE]Units trained in this city start with +15 XP.",
            "Its Great Work slot filled: +1 [ICON_HAPPINESS_1] Happiness and +15% [ICON_PRODUCTION] Production when "
            "building military units."))
    for p in (1, 2):
        put(p, "BUILDING_HUBBLE", lambda s: s.replace("[NEWLINE]+15 XP for Spaceship Parts.", ""))
    # patches 1-3: the v35.4 Honor policy Discipline grants the Discipline promotion (patches/data_upto3_discipline.xml)
    old_texts = {r["Tag"]: r.get("Text", "") for r in xmldb.load(xmldb.read_rev(xmldb.V354, pl.TEXTS))["Language_en_US"]}
    xp = ("Non-Airplane [COLOR_POSITIVE_TEXT]Military[ENDCOLOR] units gain 50% more [COLOR_POSITIVE_TEXT]Experience"
          "[ENDCOLOR] from combat.")
    disc = old_texts["TXT_KEY_POLICY_DISCIPLINE_HELP"]
    if xp not in disc:
        raise SystemExit("TXT_KEY_POLICY_DISCIPLINE_HELP (v35.4): the Experience sentence was not found")
    for p in (1, 2, 3):
        out[p]["TXT_KEY_POLICY_DISCIPLINE_HELP"] = disc.replace(
            xp, "All non-air military units get the [COLOR_POSITIVE_TEXT]Discipline[ENDCOLOR] promotion (+50% Experience).")
    # patches 1-3: the seven policy trees reworked in patch 4 keep v35.4 effects with bullet-style tooltips
    # (tools/dev/policy_texts_v354.py; user, 2026-12-12). Includes Discipline's text above.
    import policy_texts_v354
    for p in (1, 2, 3):
        out[p].update(policy_texts_v354.TEXTS)
    out[1].update(policy_texts_v354.EXPLORATION)
    # patches 1-2: Cuba's v35.4 UA without its Ideology pressure sentence (patches/data_upto2_cuba.xml; user, 2026-12-12)
    cuba = old_texts["TXT_KEY_TRAIT_CL_UC_REVOLUTION"]
    ideo = " Receive 50% less [ICON_HAPPINESS_4] Unhappiness from Ideology pressure."
    if ideo not in cuba:
        raise SystemExit("TXT_KEY_TRAIT_CL_UC_REVOLUTION (v35.4): the Ideology pressure sentence was not found")
    for p in (1, 2):
        out[p]["TXT_KEY_TRAIT_CL_UC_REVOLUTION"] = cuba.replace(ideo, "").strip()
    # ideologies rework (user, 2026-12-20): tenet resources are smaller before patch 3 (patches/data_upto2_ideology_resources.xml),
    # and Beachhead gives the v35.4 Amphibious in patch 1 (patches/data_upto1_beachhead.xml)
    def swap(p, tag, old, new):
        cur = out[p].get(tag, texts[tag])
        if old not in cur:
            raise SystemExit("%s: '%s' not found (text edited? adjust split_texts.py)" % (tag, old))
        out[p][tag] = cur.replace(old, new)
    for p in (1, 2):
        swap(p, "TXT_KEY_POLICY_SYNTHETIC_INDUSTRY_HELP", "Provides 15 [ICON_RES_OIL] Oil and 15 [ICON_RES_ALUMINUM] Aluminum.",
             "Provides 8 [ICON_RES_OIL] Oil and 8 [ICON_RES_ALUMINUM] Aluminum.")
        swap(p, "TXT_KEY_POLICY_ATOMIC_PROGRAM_HELP", "Provides 4 [ICON_RES_URANIUM] Uranium.", "Provides 2 [ICON_RES_URANIUM] Uranium.")
        swap(p, "TXT_KEY_POLICY_ATOMIC_PROGRAM_HELP", "[NEWLINE]Nuclear Missiles and Nuclear Plants need 1 less [ICON_RES_URANIUM] Uranium.", "")
    swap(1, "TXT_KEY_POLICY_BEACHHEAD_HELP", "Land units get Amphibious I.",
         "Land units get Amphibious (no combat penalty when attacking from the sea or across a river).")
    for p, rows in out.items():
        body = "".join('\t\t<Replace Tag="%s">\n\t\t\t<Text>%s</Text>\n\t\t</Replace>\n' % (t, pl.esc(x)) for t, x in sorted(rows.items()))
        open(os.path.join(pl.LAYER_DIR, "texts_patch%d.xml" % p), "w", encoding="utf-8", newline="\n").write(
            "<!-- GENERATED by tools/dev/split_texts.py: tooltips for patch %d only -->\n" % p + body)
        print("texts_patch%d.xml: %d texts" % (p, len(rows)))


if __name__ == "__main__":
    main()
