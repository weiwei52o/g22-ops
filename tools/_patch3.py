from PIL import Image
d=r"D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg\\"
# 复用 fix_card_style2 的渲染，只把阈值改成“白=实体”
src=open(r"D:\g22\_tools\_fix_card_style2.py",encoding="utf-8").read()
src=src.replace("a=int(max(0,min(255,(v-60)/120.0*255)))","a=int(max(0,min(255,(v-150)/60.0*255)))")
open(r"D:\g22\_tools\_fix_card_style3.py","w",encoding="utf-8").write(src)
print("patched")
