import os, glob, io, re
base = r"C:\Users\youyou\AppData\Roaming\ecloud\logs\36a8fe20a8c8699a5184188b5371eba0"
files = sorted(glob.glob(os.path.join(base, "*20261223*")))
print("12-23 日志文件数:", len(files), [os.path.basename(f) for f in files][:12])
tot=0; hits=[]
pat_del = re.compile(r"(删除|Delete|delete|REMOVE|移除)")
pat_g22 = re.compile(r"G22_CENTER")
for f in files:
    try:
        with io.open(f, "r", encoding="utf-8", errors="ignore") as fh:
            for i, line in enumerate(fh):
                if pat_g22.search(line) and pat_del.search(line):
                    tot += 1
                    if len(hits) < 12:
                        hits.append((os.path.basename(f), i+1, line.strip()[:300]))
    except Exception as e:
        print("ERR", f, e)
print("同时含 G22_CENTER 与删除语义的行数:", tot)
for h in hits:
    print("  ", h)
