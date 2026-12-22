import re
raw=open(r"D:\g22\_tools\_extract\client_race.xml","rb").read()
txt=raw.decode("utf-16","ignore") if raw[:2]==b"\xff\xfe" else raw.decode("utf-8","ignore")
want={"490312","202101","730206"}
for m in re.finditer(r"<Race\b[^>]*>",txt):
    tag=m.group(0)
    r=re.search(r'\bID\s*=\s*"(\d+)"',tag)
    if r and r.group(1) in want:
        print("=== "+r.group(1)+" ===")
        print(tag[:1000])
        print()
