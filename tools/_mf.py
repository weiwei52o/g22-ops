import os, hashlib
M = r"D:\g22\_newshop\server\_master\updates"
W = r"D:\g22\_newshop\server\wwwroot\web\updates"
fp = r"D:\g22\_newshop\server\_master\Launcher\files.txt"
lines = [l for l in open(fp, encoding="utf-8").read().splitlines() if l.strip() and not l.startswith("#")]
print("清单文件条目 %d" % len(lines))
bad = []; ok = 0
for ln in lines:
    p = ln.split("|")
    if len(p) < 3:
        bad.append((ln, "格式异常")); continue
    path, size, sha = p[0], p[1], p[2].lower()
    hit = None
    for tag, root in (("_master", M), ("wwwroot", W)):
        f = os.path.join(root, path.replace("/", os.sep))
        if os.path.isfile(f):
            hit = (tag, f); break
    if not hit:
        bad.append((path, "文件不存在")); continue
    tag, f = hit
    if str(os.path.getsize(f)) != size:
        bad.append((path, "大小 %s vs %d [%s]" % (size, os.path.getsize(f), tag))); continue
    h = hashlib.sha256(open(f, "rb").read()).hexdigest()
    if h != sha:
        bad.append((path, "sha 不符 [%s]" % tag)); continue
    ok += 1
print("通过 %d / %d" % (ok, len(lines)))
for p, why in bad[:30]:
    print("  %-58s %s" % (p, why))
