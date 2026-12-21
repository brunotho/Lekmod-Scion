"""Red copy of the base game's GridBlack8 frame (Grid9Black8.dds, 9-slice, 8 px border).

Used by the pending-pick note above the turn timer (MiniMapPanel) for its last 30 seconds:
the red layer must have the black box's exact shape (rounded corners, light top rim, shaded body).
Keeps the source's alpha and maps its brightness onto red, so the rim stays lighter and the
top-to-bottom shading is kept.

Source: art_sources/ui_frames/grid9black8_base.dds (extracted from Resource/DX9/UITextures.fpk).
Output: LEKMOD/Art/Lekmod (v 1)/Art/UI/ScionGrid9Red8.dds (uncompressed B8G8R8A8, one mip).
Run: python art_sources/tools/build_red_frame.py
"""
import os, subprocess, tempfile
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SRC = os.path.join(ROOT, 'art_sources', 'ui_frames', 'grid9black8_base.dds')
OUT_DIR = os.path.join(ROOT, 'LEKMOD', 'Art', 'Lekmod (v 1)', 'Art', 'UI')
NAME = 'ScionGrid9Red8'
TEXCONV = os.environ.get("TEXCONV", os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), "texconv.exe"))

im = Image.open(SRC).convert('RGBA')
px = im.load()
out = Image.new('RGBA', im.size)
po = out.load()
for y in range(im.size[1]):
    for x in range(im.size[0]):
        r, g, b, a = px[x, y]
        L = max(r, g, b)  # 0..~160: rim light, body 17 (top) .. 0 (bottom)
        # body: deep red with the source's shading doubled; rim: light red
        po[x, y] = (min(255, 120 + int(L * 1.6)), min(255, 16 + int(L * 0.55)), min(255, 12 + int(L * 0.5)), a)

png = os.path.join(tempfile.mkdtemp(), NAME + '.png')
out.save(png)
os.makedirs(OUT_DIR, exist_ok=True)
subprocess.run([TEXCONV, '-f', 'B8G8R8A8_UNORM', '-m', '1', '-y', '-o', OUT_DIR, png], check=True, stdout=subprocess.DEVNULL)
out.resize((256, 256), Image.NEAREST).save(os.path.join(ROOT, 'art_sources', 'ui_frames', NAME + '_preview.png'))
print('wrote', os.path.join(OUT_DIR, NAME + '.dds'))
