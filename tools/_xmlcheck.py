import xml.etree.ElementTree as ET, os, shutil
d=r"D:\g22\_tools\_fix_preview_1206"
for f in ("newcharacter2renewal.xml","appearancechangeframe.xml"):
    p=os.path.join(d,f)
    try:
        r=ET.parse(p).getroot()
        print("XML OK", f, "root=", r.tag, "children=", len(r))
    except Exception as e:
        print("XML BAD", f, e)
# 更新母本
old=r"D:\g22\_tools\_appearancechangeframe_new.xml"
if os.path.getsize(old)!=12580:
    shutil.copy2(old, old+".bak_previewfix_20261206")
    shutil.copy2(os.path.join(d,"appearancechangeframe.xml"), old)
    print("母本已更新 ->", os.path.getsize(old), "B（旧版备份 .bak_previewfix_20261206）")
