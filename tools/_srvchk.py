import re,glob
files=glob.glob(r"D:\g22\server_yd\server\**\PetRaceDesc.xml",recursive=True)
print("服务端表文件数:",len(files))
if files:
    t=open(files[0],"rb").read()
    txt=t.decode("utf-16","ignore") if t[:2]==b"\xff\xfe" else t.decode("utf-8","ignore")
    print("条数:",txt.count("<Pet "))
    for pid in ("490312","490098","202101","730206"):
        m=re.search(r'<Pet ID = "%s"[^>]*'%pid,txt)
        print(pid, "命中" if m else "缺失")
        if m: print("   ",m.group(0)[:340])
