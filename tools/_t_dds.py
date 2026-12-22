import os, glob, sys
from PIL import Image
src = r"D:\MabinogiPotato\data\gfx\image"
files = sorted(glob.glob(os.path.join(src, "gui_miniportrait_card_pet_*.dds")))
print("文件数", len(files))
ok = 0; bad = []
for f in files[:5]:
    try:
        im = Image.open(f)
        info = (im.size, im.mode, im.format)
        out = os.path.join(r"D:\g22\_tools\_petcard_png", os.path.basename(f).replace(".dds", ".png"))
        os.makedirs(os.path.dirname(out), exist_ok=True)
        im.convert("RGBA").save(out)
        print(os.path.basename(f), info, "->", out)
        ok += 1
    except Exception as e:
        bad.append((os.path.basename(f), str(e)[:120]))
print("成功", ok, "失败", len(bad))
for b in bad: print("  BAD", b)