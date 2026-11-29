"""A smaller padlock font icon for tooltip lines: [ICON_LEKMOD_LOCK] (user, 2026-11-29: the base [ICON_LOCKED] looked
oversized in the wonder tooltips' "Great Works placed here can't be moved out again" line).

The base glyph can't be read from the game's archives (FontIcons.dds comes out as packed sprite pieces), so the lock
is drawn: a gold body with a dark keyhole and a light shackle, all with a dark outline, about 15 px tall in the 22 px
glyph cell, sitting on the text baseline like the other icons. Supersampled x8.
Writes LEKMOD/Art/Lekmod (v 1)/UI/LekmodLockFontIcon.dds (B8G8R8A8, texconv) and LekmodLockFontIcon_22.ggxml
(the pattern of the resource font icons); the IconFontTextures / IconFontMapping rows are in CIV5Units.xml.

usage: python art_sources/tools/build_lock_font_icon.py [--preview out.png]
"""
import os, subprocess, sys, tempfile
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "LEKMOD", "Art", "Lekmod (v 1)", "UI")
TEXCONV = os.environ.get("TEXCONV", r"C:/Users/bbruno/civ-tools/texconv.exe")
N, S = 22, 8

OUTLINE = (30, 24, 12, 255)
GOLD = (226, 186, 92, 255)
GOLD_DARK = (170, 128, 48, 255)
SHACKLE = (214, 210, 196, 255)


def build():
    W = N * S
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    s = lambda v: int(round(v * S))
    # shackle: an arch above the body (outline first, then the light metal)
    d.rounded_rectangle((s(6.5), s(3.5), s(15.5), s(13)), radius=s(4.5), outline=OUTLINE, width=s(3.2))
    d.rounded_rectangle((s(7.3), s(4.3), s(14.7), s(12.2)), radius=s(3.7), outline=SHACKLE, width=s(1.6))
    # body
    d.rounded_rectangle((s(4.5), s(9.5), s(17.5), s(19)), radius=s(1.6), fill=OUTLINE)
    d.rounded_rectangle((s(5.5), s(10.5), s(16.5), s(18)), radius=s(1.0), fill=GOLD)
    d.rectangle((s(5.5), s(15.5), s(16.5), s(18)), fill=GOLD_DARK)
    d.rounded_rectangle((s(5.5), s(15.5), s(16.5), s(18)), radius=s(1.0), fill=GOLD_DARK)
    # keyhole
    d.ellipse((s(9.8), s(12), s(12.2), s(14.4)), fill=OUTLINE)
    d.rectangle((s(10.5), s(13.5), s(11.5), s(16.3)), fill=OUTLINE)
    return img.resize((N, N), Image.LANCZOS)


GGXML = """<?xml version="1.0" encoding="UTF-8" ?>
<glyphgen>
    <textures width="22" height="22">
        <texture name="" src="LekmodLockFontIcon.dds" allowcolor="1" alloweffects="1" inuse="1" />
    </textures>
    <styles count="1">
        <style name="">
            <layers count="1">
                <layer tex="" />
            </layers>
        </style>
    </styles>
    <glyphs fudgeadv="0" ascadj="-6" spacing="0" count="1" height="0" ascent="0" descent="0">
        <glyph ch="1" u="0" v="0" width="22" height="22" a="0" b="22" c="0" originx="0" originy="22" />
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
    img = build()
    if "--preview" in sys.argv:
        out = sys.argv[sys.argv.index("--preview") + 1]
        img.resize((N * 8, N * 8), Image.NEAREST).save(out)
        print("preview", out)
        return
    tmp = os.path.join(tempfile.mkdtemp(), "LekmodLockFontIcon.png")
    img.save(tmp)
    subprocess.check_call([TEXCONV, "-nologo", "-y", "-f", "B8G8R8A8_UNORM", "-m", "1", "-o", OUT, tmp], stdout=subprocess.DEVNULL)
    with open(os.path.join(OUT, "LekmodLockFontIcon_22.ggxml"), "w", newline="\r\n") as f:
        f.write(GGXML)
    print("wrote", os.path.join(OUT, "LekmodLockFontIcon.dds"))


if __name__ == "__main__":
    main()
