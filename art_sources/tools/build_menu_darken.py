"""Builds the dark gradient behind the main menu's row of buttons.

Output: LEKMOD/Art/Lekmod (v 1)/UI/LekmodMainMenuDarken.dds (3840x320, BC3): black, fully transparent at the top,
rising to 85% opacity at the bottom (ease-in curve, so the painting stays visible above the buttons).
The main menu shows it at its native size, anchored bottom centre (MainMenu.xml); 3840 px covers 4K screens.

Run: python art_sources/tools/build_menu_darken.py   (needs Pillow and civ-tools/texconv.exe)
"""
import os
import subprocess
import tempfile
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(ROOT, 'LEKMOD', 'Art', 'Lekmod (v 1)', 'UI')
NAME = 'LekmodMainMenuDarken'
W, H = 3840, 320
MAX_ALPHA = 0.85
TEXCONV = os.path.join(os.path.dirname(ROOT), 'texconv.exe')


def main():
    column = Image.new('RGBA', (1, H))
    for y in range(H):
        t = y / (H - 1)
        column.putpixel((0, y), (0, 0, 0, int(round(255 * MAX_ALPHA * t * t))))
    img = column.resize((W, H))
    tmp = tempfile.mkdtemp()
    png = os.path.join(tmp, NAME + '.png')
    img.save(png)
    subprocess.check_call([TEXCONV, '-nologo', '-y', '-f', 'BC3_UNORM', '-m', '1', '-o', OUT_DIR, png])
    print('wrote', os.path.join(OUT_DIR, NAME + '.dds'))


if __name__ == '__main__':
    main()
