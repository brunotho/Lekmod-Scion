"""Builds ScionBar116x2.dds: the base game's menu underline (bar300x2.dds, as under the in-game menu's buttons)
squeezed to 116 px, so a 116 px wide plate shows the whole bar: full in the middle, fading to both ends.
The game crops images instead of scaling them, so bar300x2/bar340x2 cut to 116 px showed only their left part
(weak on the left, full on the right). Used by the promotion templates' city plates (user 2026-12-04).

Profile taken from bar300x2.dds (Resource/DX9/UITextures.fpk): colour 223,223,176; alpha rises over the first
~45 px of 300, full, falls over the last ~45 px. Writes a 128x2 B8G8R8A8 texture with texconv.

    python art_sources/tools/build_underline_bar.py
"""
import os
import subprocess
import tempfile

from PIL import Image

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(REPO, "LEKMOD", "Art", "Lekmod (v 1)", "Art", "UI")
NAME = "ScionBar116x2"
TEXCONV = os.environ.get("TEXCONV", os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), "texconv.exe"))
WIDTH, TEX_W = 116, 128
COLOR = (223, 223, 176)
FADE = 0.15  # share of the width over which the bar fades in (and out), as in bar300x2


def alpha(x):
    t = (x + 0.5) / WIDTH
    edge = min(t, 1.0 - t) / FADE
    return int(round(255 * max(0.0, min(1.0, edge)) ** 1.5))


def main():
    im = Image.new("RGBA", (TEX_W, 2), (0, 0, 0, 0))
    for x in range(WIDTH):
        for y in range(2):
            im.putpixel((x, y), COLOR + (alpha(x),))
    os.makedirs(OUT_DIR, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        png = os.path.join(tmp, NAME + ".png")
        im.save(png)
        subprocess.run([TEXCONV, "-nologo", "-y", "-f", "B8G8R8A8_UNORM", "-m", "1", "-o", OUT_DIR, png], check=True,
                       stdout=subprocess.DEVNULL)
    print(os.path.join(OUT_DIR, NAME + ".dds"))


if __name__ == "__main__":
    main()
