import re, os
raw=open(r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml','rb').read().decode('utf-16')
for pid in ['640101','640102','640103','640104','640105','640106','640107']:
    m=re.search(r'<Pet ID = "%s"[^>]*>'%pid, raw)
    if not m:
        print(pid,'表里没有'); continue
    blk=m.group(0)
    ci=re.search(r'Card_Icon = "([^"]*)"', blk)
    desc=re.search(r'Init_Desc = "([^"]*)"', blk)
    tx=re.search(r'Card_Texture = "([^"]*)"', blk)
    path=ci.group(1) if ci else '(无图标字段)'
    ex=os.path.exists(os.path.join(r'D:\MabinogiPotato', path.replace('/',os.sep))) if ci else False
    print(pid, '| desc=', desc.group(1) if desc else '?', '| tex=', tx.group(1) if tx else '?', '| icon=', path, '| 文件存在=', ex)
