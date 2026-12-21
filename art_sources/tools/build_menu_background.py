"""Build a main menu background DDS from a painting.

    python art_sources/tools/build_menu_background.py <source image> <out .dds> [--keep <source copy .jpg>]

Cover-scales the picture to 1920x1200 (centre crop), writes BC1 (no alpha) with one mip via texconv, like
LEKMOD/Art/Lekmod (v 1)/UI/scion_menu_background.dds. --keep also saves the 1920x1200 crop as the filed source
(art_sources/menu_backgrounds/). See art_sources/README.md, "Main menu backgrounds".
"""
import os, shutil, subprocess, sys, tempfile
from PIL import Image

W, H = 1920, 1200
TEXCONV = os.environ.get("TEXCONV", os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))), "texconv.exe"))


def cover(im):
    s = max(W / im.width, H / im.height)
    im = im.convert("RGB").resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    x, y = (im.width - W) // 2, (im.height - H) // 2
    return im.crop((x, y, x + W, y + H))


def main():
    src, out = sys.argv[1], sys.argv[2]
    im = cover(Image.open(src))
    if "--keep" in sys.argv:
        im.save(sys.argv[sys.argv.index("--keep") + 1], quality=92)
    tmp = tempfile.mkdtemp()
    png = os.path.join(tmp, os.path.splitext(os.path.basename(out))[0] + ".png")
    im.save(png)
    subprocess.run([TEXCONV, "-nologo", "-y", "-f", "BC1_UNORM", "-m", "1", "-o", tmp, png], check=True,
                   stdout=subprocess.DEVNULL)
    shutil.move(os.path.splitext(png)[0] + ".dds", out)
    shutil.rmtree(tmp)
    print("%s  %.1f MB" % (out, os.path.getsize(out) / 1e6))


if __name__ == "__main__":
    main()
