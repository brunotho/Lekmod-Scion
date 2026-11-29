"""Ring for empty specialist slots in the city screen (user, 2026-11-29).

The base empty slot (CitizenEmpty.dds) is a solid dark disc, so the faint specialist the city screen shows inside
an empty slot (15% alpha) disappeared into it and the slot looked plain grey. This ring has a transparent centre and
a light rim like the specialist icons' own, so the faint specialist shows and the rim is as strong as a worked slot's.

Run from the repo root: python art_sources/tools/build_slot_ring.py [--preview out.png]
"""
import os, subprocess, sys, tempfile
from PIL import Image, ImageDraw

OUT = os.path.join('LEKMOD', 'Art', 'Lekmod (v 1)', 'UI', 'lekmod_slot_ring32.dds')
TEXCONV = os.environ.get('TEXCONV', r'C:\Users\bbruno\civ-tools\texconv.exe')
N = 32
S = 8   # supersampling


def build():
    W = N * S
    img = Image.new('RGBA', (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = W / 2
    # outer dark edge, light rim, inner dark edge (the specialist icons' rim: a beige line between two dark ones)
    for r, col in ((15.0, (40, 40, 30, 200)), (14.0, (236, 234, 210, 255)), (12.2, (120, 118, 92, 220)), (11.2, None)):
        rr = r * S
        if col is None:
            d.ellipse((c - rr, c - rr, c + rr, c + rr), fill=(0, 0, 0, 0))
        else:
            d.ellipse((c - rr, c - rr, c + rr, c + rr), fill=col)
    return img.resize((N, N), Image.LANCZOS)


def main():
    img = build()
    if '--preview' in sys.argv:
        out = sys.argv[sys.argv.index('--preview') + 1]
        img.resize((N * 8, N * 8), Image.NEAREST).save(out)
        print('preview', out)
        return
    tmp = os.path.join(tempfile.mkdtemp(), os.path.basename(OUT).replace('.dds', '.png'))
    img.save(tmp)
    subprocess.check_call([TEXCONV, '-nologo', '-y', '-f', 'B8G8R8A8_UNORM', '-m', '1', '-o', os.path.dirname(OUT), tmp])
    print('wrote', OUT)


if __name__ == '__main__':
    main()
