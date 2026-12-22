import os, glob
from PIL import Image
src = r"D:\MabinogiPotato\data\gfx\image"
files = sorted(glob.glob(os.path.join(src, "gui_miniportrait_card_pet_*.dds")))
outdir = r"D:\g22\_tools\_petcard_png"
os.makedirs(outdir, exist_ok=True)
stats = []
for f in files:
    try:
        im = Image.open(f).convert("RGBA")
        a = im.split()[3]
        mn, mx = a.getextrema()
        stats.append((os.path.basename(f), im.size, mn, mx))
        im.resize((96,96), Image.LANCZOS).save(os.path.join(outdir, os.path.basename(f).replace(".dds",".png")))
    except Exception as e:
        print("BAD", os.path.basename(f), str(e)[:80])
print("总数", len(files))
opaque = [s for s in stats if s[2] == 255]
print("全不透明(alpha最小=255):", len(opaque))
alpha = [s for s in stats if s[2] < 255]
print("含透明:", len(alpha))
for s in alpha[:5]: print("  ", s)
for s in opaque[:3]: print("  不透明样例", s[0], s[1])