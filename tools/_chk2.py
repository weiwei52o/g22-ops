import hashlib
for p in (r"D:\MabinogiPotato\package\470_SQ.pack",
          r"D:\MabinogiPotato\package\470_SQ.pack.bak_previewfix_20261206"):
    h=hashlib.sha256()
    with open(p,"rb") as f:
        for b in iter(lambda: f.read(1<<22), b""): h.update(b)
    with open(p,"rb") as f:
        f.seek(426153723); s=f.read(24)
    with open(p,"rb") as f:
        f.seek(46090904); s2=f.read(16)
    print("%s\n  sha=%s\n  @426153723=%s\n  @旧off46090904=%s" % (p.split(chr(92))[-1], h.hexdigest()[:16], s.hex(), s2.hex()))
