import re
raw=open(r"D:\g22\_tools\_extract\client_race.xml","rb").read()
txt=raw.decode("utf-16","ignore") if raw[:2]==b"\xff\xfe" else raw.decode("utf-8","ignore")
for pid in ("490312","202101","730206"):
    m=re.search(r'<Race ID = "%s".*?>'%pid,txt)
    print("=== "+pid+" ===")
    print(m.group(0)[:900] if m else "缺失")
    print()
