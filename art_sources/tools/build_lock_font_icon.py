"""A smaller padlock font icon for tooltip lines: [ICON_LEKMOD_LOCK].

User, 2026-11-29: the base [ICON_LOCKED] looked oversized in the wonder tooltips' "Great Works placed here can't be
moved out again" line; a hand-drawn smaller lock had the right size but looked different from the padlock on the
Great Work slots (which is the base [ICON_LOCKED]). So this icon is the base glyph itself, drawn smaller.

How: the base FontIcons.dds can't be extracted (its .fpk entry is packed in a Firaxis format), but a ggxml can point
at it by name. ICON_LOCKED is glyph 55 at u=220, v=88, 22x22 in a 256x256 sheet (Expansion2 FontIcons.ggxml).
Declaring the sheet SIZE x 256 / 22 wide and scaling u/v/width/height by the same factor samples the same 22x22
region while the glyph is drawn SIZE px (the game normalizes u/v by the declared texture size; unverified in game
as of 2026-11-29: if the icon shows a wrong piece of the sheet, the engine uses the real texture size instead).

Writes LEKMOD/Art/Lekmod (v 1)/UI/LekmodLockFontIcon_22.ggxml; the IconFontTextures / IconFontMapping rows are in
CIV5Units.xml.

usage: python art_sources/tools/build_lock_font_icon.py [size]   (default 16)
"""
import os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "LEKMOD", "Art", "Lekmod (v 1)", "UI")
BASE_U, BASE_V, BASE_N, SHEET = 220, 88, 22, 256

GGXML = """<?xml version="1.0" encoding="UTF-8" ?>
<glyphgen>
    <textures width="{tw}" height="{tw}">
        <texture name="" src="FontIcons.dds" allowcolor="1" alloweffects="1" inuse="1" />
    </textures>
    <styles count="1">
        <style name="">
            <layers count="1">
                <layer tex="" />
            </layers>
        </style>
    </styles>
    <glyphs fudgeadv="0" ascadj="-6" spacing="0" count="1" height="0" ascent="0" descent="0">
        <glyph ch="1" u="{u}" v="{v}" width="{n}" height="{n}" a="0" b="{n}" c="0" originx="0" originy="{n}" />
    </glyphs>
    <imports />
    <toolonly>
        <metainfo pt="0.000000" width="256" height="256" alphabias="64" maxsize="256" bestfit="0" pow2="1" freetype="2" fontsrc="" />
        <glyphsets>
            <set name="GlyphSetAscii" />
        </glyphsets>
    </toolonly>
</glyphgen>
"""


def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 16
    k = n / BASE_N
    tw, u, v = round(SHEET * k), round(BASE_U * k), round(BASE_V * k)
    with open(os.path.join(OUT, "LekmodLockFontIcon_22.ggxml"), "w", newline="\r\n") as f:
        f.write(GGXML.format(tw=tw, u=u, v=v, n=n))
    print("wrote ggxml: sheet", tw, "glyph", u, v, n)


if __name__ == "__main__":
    main()
