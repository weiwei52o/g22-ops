# -*- coding: utf-8 -*-
p=r"D:\MabinogiPotato\data\local\code\interface.china.txt"
t=open(p,"rb").read().decode("utf-8-sig")
low=t.lower()
keys=["attendance","출석","plw_event.42","plw_event.43"]
for k in keys:
    i=low.find(k.lower())
    if i>=0:
        print(f"--- interface [{k}] @{i}")
        print("   ", t[max(0,i-300):i+300].replace("\r","").replace("\n"," | ")[:700])
print("\n=== 所有含 attendance 的行号 ===")
for ln in t.splitlines():
    if "attendance" in ln.lower():
        print("  ", ln[:180])
