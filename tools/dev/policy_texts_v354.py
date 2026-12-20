"""Patches 1-3: the policy trees reworked in patch 4 (Tradition, Liberty, Honor, Piety, Patronage, Commerce, Rationalism)
keep their v35.4 effects there, but their tooltips use the bullet style of the reworked trees (user, 2026-12-12: same
claims as the v35.4 texts, reformatted). Used by tools/dev/split_texts.py; branch texts are pre-wrapped like
tools/wrap_branch_texts.py does for the current ones."""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from wrap_branch_texts import wrap  # noqa: E402

B = "[NEWLINE][ICON_BULLET]"


def policy(name, *lines):
    return "[COLOR_POSITIVE_TEXT]%s[ENDCOLOR]" % name + "".join(B + l for l in lines)


def branch(name, adopt, complete):
    t = "Adopting %s:" % name + "".join(B + l for l in adopt)
    t += "[NEWLINE][NEWLINE]Completing the %s tree:" % name + "".join(B + l for l in complete)
    return wrap(t)


INDUSTRIAL = "[COLOR_CYAN]Industrial Era[ENDCOLOR]"

TEXTS = {
    # ---- Tradition
    "TXT_KEY_POLICY_BRANCH_TRADITION_HELP": branch("Tradition", [
        "+3 [ICON_CULTURE] Culture from the [ICON_BUILDING_PALACE] Palace",
        "Cities expand their borders faster",
        "Unlocks building the [ICON_WONDER_HANGING_GARDEN] Hanging Gardens",
    ], [
        "+15% [ICON_FOOD] Growth in all cities",
        "A free [ICON_BUILDING_AQUEDUCT] Aqueduct in your first 4 cities",
        "Buy [ICON_GREAT_ENGINEER] Great Engineers with [ICON_PEACE] Faith from the %s on" % INDUSTRIAL,
    ]),
    "TXT_KEY_POLICY_ARISTOCRACY_HELP": policy("Aristocracy",
        "+15% [ICON_PRODUCTION] Production toward [COLOR_POSITIVE_TEXT]Wonders[ENDCOLOR]",
        "+1 [ICON_HAPPINESS_1] Happiness for every 10 [ICON_CITIZEN] Citizens in a city"),
    "TXT_KEY_POLICY_OLIGARCHY_HELP": policy("Oligarchy",
        "[COLOR_POSITIVE_TEXT]Garrisoned[ENDCOLOR] units cost no maintenance",
        "+50% [ICON_RANGE_STRENGTH] Ranged Combat Strength in cities with a [COLOR_POSITIVE_TEXT]Garrison[ENDCOLOR]"),
    "TXT_KEY_POLICY_LEGALISM_HELP": policy("Legalism",
        "A free [COLOR_POSITIVE_TEXT]Culture building[ENDCOLOR] in your first 4 cities",
        "+2 [ICON_CULTURE] Culture from [COLOR_POSITIVE_TEXT]National Wonders[ENDCOLOR]"),
    "TXT_KEY_POLICY_LANDED_ELITE_HELP": policy("Landed Elite",
        "+15% [ICON_FOOD] Growth in the [ICON_CAPITAL] Capital",
        "+2 [ICON_FOOD] Food in the [ICON_CAPITAL] Capital"),
    "TXT_KEY_POLICY_MONARCHY_HELP": policy("Monarchy",
        "+1 [ICON_GOLD] Gold for every 2 [ICON_CITIZEN] Citizens in the [ICON_CAPITAL] Capital",
        "-1 [ICON_HAPPINESS_4] Unhappiness for every 2 [ICON_CITIZEN] Citizens in the [ICON_CAPITAL] Capital"),
    # ---- Liberty
    "TXT_KEY_POLICY_BRANCH_LIBERTY_HELP": branch("Liberty", [
        "+1 [ICON_CULTURE] Culture in every city",
        "Unlocks building the [ICON_WONDER_PYRAMID] Pyramids",
    ], [
        "A free [ICON_GREAT_PEOPLE] Great Person of your choice appears near the [ICON_CAPITAL] Capital",
        "+33% [ICON_PRODUCTION] Production toward [COLOR_POSITIVE_TEXT]National Wonders[ENDCOLOR]",
        "+15% [ICON_PRODUCTION] Production toward buildings a [COLOR_POSITIVE_TEXT]National Wonder[ENDCOLOR] requires",
    ]),
    "TXT_KEY_POLICY_COLLECTIVE_RULE_HELP": policy("Collective Rule",
        "[ICON_UNIT_SETTLER] Settlers are trained 50% faster in the [ICON_CAPITAL] Capital",
        "A free [ICON_UNIT_SETTLER] Settler appears near the [ICON_CAPITAL] Capital"),
    "TXT_KEY_POLICY_CITIZENSHIP_HELP": policy("Citizenship",
        "Workers build [COLOR_POSITIVE_TEXT]Tile Improvements[ENDCOLOR] 25% faster",
        "A free [ICON_WORKER] Worker appears near the [ICON_CAPITAL] Capital"),
    "TXT_KEY_POLICY_REPUBLIC_HELP": policy("Republic",
        "+1 [ICON_PRODUCTION] Production in every city",
        "+5% [ICON_PRODUCTION] Production toward [COLOR_POSITIVE_TEXT]Buildings[ENDCOLOR]"),
    "TXT_KEY_POLICY_REPRESENTATION_HELP": policy("Representation",
        "Each city you found raises the [ICON_CULTURE] Culture cost of [COLOR_POSITIVE_TEXT]Policies[ENDCOLOR] 33% less",
        "+1 [ICON_GOLD] Gold from [ICON_BUILDING_MONUMENT] Monuments",
        "Starts a [ICON_GOLDEN_AGE] Golden Age"),
    # Liberty's Meritocracy is "Civic Infrastructure" in every patch (ideologies rework, user 2026-12-20: Freedom and
    # Order have a Meritocracy tenet from patch 1); its name text is a KEEPTEXT in patches/layer4.txt
    "TXT_KEY_POLICY_MERITOCRACY_HELP": policy("Civic Infrastructure",
        "+1 [ICON_HAPPINESS_1] Happiness for each city connected to the [ICON_CAPITAL] Capital",
        "+15% [ICON_GOLD] Gold from [ICON_CONNECTED] City Connections",
        "-5% [ICON_HAPPINESS_4] Unhappiness from [ICON_CITIZEN] Citizens in non-occupied cities"),
    # ---- Honor
    "TXT_KEY_POLICY_BRANCH_HONOR_HELP": branch("Honor", [
        "+33% [ICON_STRENGTH] Combat Strength against [COLOR_POSITIVE_TEXT]Barbarians[ENDCOLOR]",
        "[ICON_CULTURE] Culture for each enemy unit killed",
        "Unlocks building the [ICON_WONDER_STATUE_ZEUS] Statue of Zeus",
    ], [
        "[ICON_RESEARCH] Science for each enemy unit killed",
        "+1 [ICON_FOOD] Food in every city",
        "+1 [ICON_FOOD] Food from [ICON_BUILDING_BARRACKS] Barracks and [ICON_BUILDING_ARMORY] Armories",
        "Buy [ICON_GREAT_GENERAL] Great Generals with [ICON_PEACE] Faith from the %s on" % INDUSTRIAL,
    ]),
    "TXT_KEY_POLICY_WARRIOR_CODE_HELP": policy("Warrior Code",
        "4 units cost no maintenance",
        "2 free [ICON_UNIT_WARRIOR] Warriors appear",
        "[ICON_GOLD] Gold for each enemy unit killed"),
    "TXT_KEY_POLICY_DISCIPLINE_HELP": policy("Discipline",
        "+100% [ICON_PRODUCTION] Production toward the Heroic Epic",
        "The Heroic Epic provides +4 [ICON_HAPPINESS_1] Happiness, +4 [ICON_FOOD] Food, +4 [ICON_PRODUCTION] Production, "
        "+4 [ICON_GOLD] Gold and +4 [ICON_CULTURE] Culture",
        "All non-air military units get the [COLOR_POSITIVE_TEXT]Discipline[ENDCOLOR] promotion (+50% Experience)"),
    "TXT_KEY_POLICY_MILITARY_TRADITION_HELP": policy("Military Tradition",
        "+50% [ICON_PRODUCTION] Production toward [ICON_BUILDING_COURTHOUSE] Courthouses",
        "Courthouses provide +3 [ICON_FOOD] Food, +3 [ICON_PRODUCTION] Production and +3 [ICON_GOLD] Gold",
        "[COLOR_POSITIVE_TEXT]Citadels[ENDCOLOR] provide +2 [ICON_RESEARCH] Science, +2 [ICON_CULTURE] Culture and +1 [ICON_FOOD] Food"),
    "TXT_KEY_POLICY_MILITARY_CASTE_HELP": policy("Military Caste",
        "[COLOR_POSITIVE_TEXT]Garrisoned[ENDCOLOR] units cost no maintenance",
        "Each garrisoned unit provides its city +2 [ICON_CULTURE] Culture and +1 [ICON_HAPPINESS_1] Happiness",
        "[ICON_BUILDING_COURTHOUSE] Courthouses provide +2 [ICON_HAPPINESS_1] Happiness"),
    "TXT_KEY_POLICY_PROFESSIONAL_ARMY_HELP": policy("Professional Army",
        "+100% [ICON_PRODUCTION] Production toward [ICON_BUILDING_BARRACKS] Barracks, [ICON_BUILDING_ARMORY] Armories and "
        "[ICON_BUILDING_MILITARY_ACADEMY] Military Academies",
        "They each provide +1 [ICON_PRODUCTION] Production, +1 [ICON_CULTURE] Culture and +1 [ICON_GOLD] Gold"),
    # ---- Piety
    "TXT_KEY_POLICY_BRANCH_PIETY_HELP": branch("Piety", [
        "+1 [ICON_CULTURE] Culture and +1 [ICON_PEACE] Faith from the [ICON_BUILDING_PALACE] Palace",
        "+50% [ICON_PRODUCTION] Production toward [ICON_BUILDING_SHRINE] Shrines and [ICON_BUILDING_TEMPLE] Temples",
        "Unlocks building the [ICON_WONDER_MOSQUE_OF_DJENNE] Great Mosque of Djenne",
    ], [
        "A [ICON_PROPHET] Great Prophet appears",
        "[COLOR_POSITIVE_TEXT]Holy Sites[ENDCOLOR] provide +1 [ICON_FOOD] Food and +3 [ICON_CULTURE] Culture",
        "A free [ICON_BUILDING_GARDEN] Garden in your first 4 cities",
        "Buy 1 [ICON_GREAT_PEOPLE] Great Person of every kind except [ICON_GREAT_SCIENTIST] Great Scientists with "
        "[ICON_PEACE] Faith from the %s on" % INDUSTRIAL,
    ]),
    "TXT_KEY_POLICY_ORGANIZED_RELIGION_HELP": policy("Organized Religion",
        "+1 [ICON_PEACE] Faith and +1 [ICON_CULTURE] Culture from [ICON_BUILDING_SHRINE] Shrines and [ICON_BUILDING_TEMPLE] Temples"),
    "TXT_KEY_POLICY_MANDATE_OF_HEAVEN_HELP": policy("Mandate of Heaven",
        "+1 [ICON_PRODUCTION] Production and +1 [ICON_PEACE] Faith from the [ICON_BUILDING_PALACE] Palace",
        "+1 [ICON_HAPPINESS_1] Happiness from each [ICON_BUILDING_TEMPLE] Temple",
        "[COLOR_POSITIVE_TEXT]Religious units[ENDCOLOR] and [COLOR_POSITIVE_TEXT]buildings[ENDCOLOR] cost 20% less [ICON_PEACE] Faith"),
    "TXT_KEY_POLICY_THEOCRACY_HELP": policy("Theocracy",
        "+1 [ICON_GOLD] Gold from each [ICON_BUILDING_SHRINE] Shrine and [ICON_BUILDING_TEMPLE] Temple",
        "[COLOR_POSITIVE_TEXT]Holy Sites[ENDCOLOR] provide +3 [ICON_GOLD] Gold",
        "+33% [ICON_GOLD] Gold in the city with the [ICON_BUILDING_GRAND_TEMPLE] Grand Temple"),
    "TXT_KEY_POLICY_REFORMATION_HELP": policy("Reformation",
        "A bonus [COLOR_POSITIVE_TEXT]Reformation[ENDCOLOR] belief if you founded a [ICON_RELIGION] Religion",
        "Cities expand their borders 15% faster"),
    "TXT_KEY_POLICY_FREE_RELIGION_HELP": policy("Religious Tolerance",
        "Cities with a majority [ICON_RELIGION] Religion also get the [ICON_RELIGION_PANTHEON] Pantheon belief of the "
        "city's second most popular [ICON_RELIGION] Religion",
        "+2 [ICON_RESEARCH] Science from each [ICON_BUILDING_TEMPLE] Temple",
        "+25% [ICON_RESEARCH] Science in the city with the [ICON_BUILDING_GRAND_TEMPLE] Grand Temple"),
    # ---- Patronage
    "TXT_KEY_POLICY_BRANCH_PATRONAGE_HELP": branch("Patronage", [
        "Your [ICON_INFLUENCE] Influence with every City-State rests 20 higher",
        "Unlocks building the [ICON_WONDER_FORBIDDEN_PALACE] Forbidden Palace",
    ], [
        "[COLOR_POSITIVE_TEXT]Allied[ENDCOLOR] City-States sometimes gift you [ICON_GREAT_PEOPLE] Great People",
        "+50% [ICON_FOOD] Food, [ICON_CULTURE] Culture and [ICON_PEACE] Faith from [COLOR_POSITIVE_TEXT]Friendly[ENDCOLOR] "
        "and [COLOR_POSITIVE_TEXT]Allied[ENDCOLOR] City-States",
        "[COLOR_POSITIVE_TEXT]Militaristic[ENDCOLOR] City-States send two units per gift",
    ]),
    "TXT_KEY_POLICY_PHILANTHROPY_HELP": policy("Philanthropy",
        "[ICON_GOLD] Gold gifts to City-States give 25% more [ICON_INFLUENCE] Influence",
        "[ICON_INFLUENCE] Influence with City-States decays 25% slower"),
    "TXT_KEY_POLICY_CONSULATES_HELP": policy("Consulates",
        "+1 [COLOR_POSITIVE_TEXT]Delegate[ENDCOLOR] in the [COLOR_POSITIVE_TEXT]World Congress[ENDCOLOR]",
        "+1 more [COLOR_POSITIVE_TEXT]Delegate[ENDCOLOR] for each [COLOR_CYAN]Era[ENDCOLOR] after the [COLOR_CYAN]Renaissance[ENDCOLOR]"),
    "TXT_KEY_POLICY_SCHOLASTICISM_HELP": policy("Scholasticism",
        "[COLOR_POSITIVE_TEXT]Friendly[ENDCOLOR] and [COLOR_POSITIVE_TEXT]Allied[ENDCOLOR] City-States give [ICON_RESEARCH] "
        "Science each turn, more in later eras",
        "[COLOR_POSITIVE_TEXT]Allies[ENDCOLOR] give more than [COLOR_POSITIVE_TEXT]Friends[ENDCOLOR]"),
    "TXT_KEY_POLICY_CULTURAL_DIPLOMACY_HELP": policy("Cultural Diplomacy",
        "+100% [COLOR_POSITIVE_TEXT]Strategic[ENDCOLOR] resources from City-States",
        "+50% [ICON_HAPPINESS_1] Happiness from [COLOR_POSITIVE_TEXT]Luxury[ENDCOLOR] resources City-States give you"),
    "TXT_KEY_POLICY_MERCHANT_CONFEDERACY_HELP": policy("Merchant Confederacy",
        "[ICON_INTERNATIONAL_TRADE] Trade Routes with City-States give +2 [ICON_FOOD] Food, +2 [ICON_PRODUCTION] "
        "Production and +1 [ICON_INFLUENCE] Influence per turn"),
    # ---- Commerce
    "TXT_KEY_POLICY_BRANCH_COMMERCE_HELP": branch("Commerce", [
        "Earn [ICON_GREAT_MERCHANT] Great Merchants 33% faster",
        "Unlocks building [ICON_WONDER_BIG_BEN] Big Ben",
    ], [
        "2 free [ICON_GREAT_MERCHANT] Great Merchants",
        "Double [ICON_GOLD] Gold from [ICON_GREAT_MERCHANT] Great Merchant [COLOR_POSITIVE_TEXT]Trade Missions[ENDCOLOR]",
        "+1 [ICON_FOOD] Food from [COLOR_POSITIVE_TEXT]Trading Posts[ENDCOLOR] and [COLOR_POSITIVE_TEXT]Caers[ENDCOLOR]",
        "Buy [ICON_GREAT_MERCHANT] Great Merchants with [ICON_PEACE] Faith from the %s on" % INDUSTRIAL,
    ]),
    "TXT_KEY_POLICY_TRADE_UNIONS_HELP": policy("Mercenary Army",
        "Buy [ICON_UNIT_GERMAN_LANDSKNECHT] Landsknechts from [ICON_TECH_CIVIL_SERVICE] [COLOR_CYAN]Civil Service[ENDCOLOR] on",
        "Buy [ICON_UNIT_FRENCH_FOREIGNLEGION] Foreign Legions from [ICON_TECH_REPLACEABLE_PARTS] "
        "[COLOR_CYAN]Replaceable Parts[ENDCOLOR] on"),
    "TXT_KEY_POLICY_ENTREPRENEURSHIP_HELP": policy("Entrepreneurship",
        "25% less maintenance for [COLOR_POSITIVE_TEXT]Roads[ENDCOLOR], [COLOR_POSITIVE_TEXT]Railroads[ENDCOLOR] and "
        "[COLOR_POSITIVE_TEXT]Buildings[ENDCOLOR]",
        "+2 [ICON_INTERNATIONAL_TRADE] Trade Routes"),
    "TXT_KEY_POLICY_MERCANTILISM_HELP": policy("Mercantilism",
        "Buying in cities costs 20% less [ICON_GOLD] Gold",
        "+2 [ICON_RESEARCH] Science from every [ICON_BUILDING_MARKET] Market, [ICON_BUILDING_BANK] Bank and "
        "[ICON_BUILDING_STOCK_EXCHANGE] Stock Exchange"),
    "TXT_KEY_POLICY_CARAVANS_HELP": policy("Silk Road",
        "+50% [ICON_PRODUCTION] Production toward [ICON_BUILDING_MARKET] Markets, [ICON_BUILDING_BANK] Banks and "
        "[ICON_BUILDING_STOCK_EXCHANGE] Stock Exchanges"),
    "TXT_KEY_POLICY_PROTECTIONISM_HELP": policy("Protectionism",
        "+1 [ICON_FOOD] Food and +4 [ICON_GOLD] Gold from every [COLOR_POSITIVE_TEXT]Customs House[ENDCOLOR]",
        "+4 [ICON_PRODUCTION] Production, +4 [ICON_CULTURE] Culture and +4 [ICON_HAPPINESS_1] Happiness from the "
        "[COLOR_POSITIVE_TEXT]East India Trade Company[ENDCOLOR]"),
    # ---- Rationalism
    "TXT_KEY_POLICY_BRANCH_RATIONALISM_HELP": branch("Rationalism", [
        "Earn [ICON_GREAT_SCIENTIST] Great Scientists 20% faster",
        "Unlocks building the [ICON_WONDER_PORCELAIN_TOWER] Porcelain Tower",
    ], [
        "+10% [ICON_RESEARCH] Science while your empire is [ICON_HAPPINESS_1] Happy",
    ]),
    "TXT_KEY_POLICY_SECULARISM_HELP": policy("Secularism",
        "+2 [ICON_RESEARCH] Science from every [ICON_CITIZEN] Specialist"),
    "TXT_KEY_POLICY_HUMANISM_HELP": policy("Humanism",
        "+50% [ICON_PRODUCTION] Production toward [ICON_BUILDING_LIBRARY] Libraries, [ICON_BUILDING_UNIVERSITY] "
        "Universities, [ICON_BUILDING_OBSERVATORY] Observatories, [ICON_BUILDING_PUBLIC_SCHOOL] Public Schools and "
        "[ICON_BUILDING_LABORATORY] Research Labs"),
    "TXT_KEY_POLICY_FREE_THOUGHT_HELP": policy("Free Thought",
        "+4 [ICON_RESEARCH] Science from every [COLOR_POSITIVE_TEXT]Customs House[ENDCOLOR] and "
        "[COLOR_POSITIVE_TEXT]Academy[ENDCOLOR]",
        "+1 [ICON_RESEARCH] Science from every [COLOR_POSITIVE_TEXT]Trading Post[ENDCOLOR], "
        "[COLOR_POSITIVE_TEXT]Brazilwood Camp[ENDCOLOR], [COLOR_POSITIVE_TEXT]Caer[ENDCOLOR] and "
        "[COLOR_POSITIVE_TEXT]Chateau[ENDCOLOR]"),
    "TXT_KEY_POLICY_SOVEREIGNTY_HELP": policy("Sovereignty",
        "+1 [ICON_GOLD] Gold from [ICON_RESEARCH] Science buildings"),
    "TXT_KEY_POLICY_SCIENTIFIC_REVOLUTION_HELP": policy("Scientific Revolution",
        "A free [ICON_GREAT_SCIENTIST] Great Scientist appears"),
}

# Patch 1 only: Exploration is reworked in patch 2.
EXPLORATION = {
    "TXT_KEY_POLICY_BRANCH_EXPLORATION_HELP": branch("Exploration", [
        "+1 [ICON_MOVES] Movement and +1 Sight for naval military units",
        "Allows training [ICON_UNIT_SPANISH_CONQUISTADOR] Conquistadors",
        "Unlocks building the [COLOR_POSITIVE_TEXT]Tower of Belem[ENDCOLOR]",
    ], [
        "+1 [ICON_GOLD] Gold from [COLOR_POSITIVE_TEXT]Coast[ENDCOLOR], [COLOR_POSITIVE_TEXT]Ocean[ENDCOLOR] and "
        "[COLOR_POSITIVE_TEXT]Lake[ENDCOLOR] tiles without resources or improvements",
        "+1 [ICON_HAPPINESS_1] Happiness from each [COLOR_POSITIVE_TEXT]Luxury[ENDCOLOR] resource",
        "A [ICON_GREAT_ADMIRAL] Great Admiral appears",
        "Earn [ICON_GREAT_ADMIRAL] Great Admirals twice as fast",
        "Buy [ICON_GREAT_ADMIRAL] Great Admirals with [ICON_PEACE] Faith from the %s on" % INDUSTRIAL,
    ]),
    "TXT_KEY_POLICY_MARITIME_INFRASTRUCTURE_HELP": policy("Maritime Infrastructure",
        "+2 [ICON_PRODUCTION] Production in all cities",
        "+50% [ICON_PRODUCTION] Production toward [ICON_BUILDING_LIGHTHOUSE] Lighthouses, [ICON_BUILDING_HARBOR] Harbors "
        "and [ICON_BUILDING_SEAPORT] Seaports"),
    "TXT_KEY_POLICY_NAVAL_TRADITION_HELP": policy("Naval Tradition",
        "+1 [ICON_HAPPINESS_1] Happiness and +1 [ICON_CULTURE] Culture from each [ICON_BUILDING_LIGHTHOUSE] Lighthouse, "
        "[ICON_BUILDING_HARBOR] Harbor and [ICON_BUILDING_SEAPORT] Seaport"),
    "TXT_KEY_POLICY_MERCHANT_NAVY_HELP": policy("Colonialism",
        "Newly founded cities start with 2 extra [ICON_CITIZEN] Population",
        "A free [ICON_WORKER] Worker, 6 additional tiles and 2 [ICON_HAPPINESS_1] Happiness for each newly founded city"),
    "TXT_KEY_POLICY_NAVIGATION_SCHOOL_HELP": policy("Navigation Schools",
        "+2 [ICON_RESEARCH] Science in all cities",
        "+10% [ICON_STRENGTH] Combat Strength for naval military units"),
    "TXT_KEY_POLICY_TREASURE_FLEETS_HELP": policy("Treasure Fleets",
        "+1 [ICON_FOOD] Food and +1 [ICON_PRODUCTION] Production from [COLOR_POSITIVE_TEXT]Coast[ENDCOLOR] and "
        "[COLOR_POSITIVE_TEXT]Ocean[ENDCOLOR] tiles without resources or improvements",
        "+1 [ICON_PRODUCTION] Production from [COLOR_POSITIVE_TEXT]Lake[ENDCOLOR] tiles without resources or improvements"),
}
