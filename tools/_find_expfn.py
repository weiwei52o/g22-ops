# -*- coding: utf-8 -*-
import pefile, capstone
p=r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
pe=pefile.PE(p, fast_load=False)
print("ImageBase",hex(pe.OPTIONAL_HEADER.ImageBase))
names=[]
for e in getattr(pe,'DIRECTORY_ENTRY_EXPORT',[]).symbols:
    if e.name:
        n=e.name.decode(errors='replace')
        if 'SkillExp' in n or 'Train' in n:
            names.append((n,hex(e.address)))
print("=== 导出符号（SkillExp/Train）===")
for n,a in names: print("  %-80s %s"%(n,a))
print("导出总数",len(getattr(pe,'DIRECTORY_ENTRY_EXPORT',[]).symbols))
# 精确定位目标函数
for e in getattr(pe,'DIRECTORY_ENTRY_EXPORT',[]).symbols:
    if e.name and b'GetSkillExpBonusFactorByLevel' in e.name:
        print("目标:",e.name.decode(),"RVA",hex(e.address))
