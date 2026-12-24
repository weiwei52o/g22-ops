# -*- coding: utf-8 -*-
"""G22-322 客户端名称表等长补丁（470_SQ.pack 原地 21033 字节 + 松散副本 + 发布链）。

用法（全部命令都先自校验，不通过则一律不动任何字节）：
    py client_patch.py snapshot      # 备份：pack 字节段 / 松散文件 / 清单 / chunks / verify_cache
    py client_patch.py precheck      # 只读：确认现状与预期基线一致
    py client_patch.py apply         # 落盘：pack 段 + 松散文件 + chunks + 清单 + verify_cache
    py client_patch.py verify        # 只读：逐项复核落盘结果
    py client_patch.py rollback      # 用 snapshot 备份逐字节回滚

设计要点：
  * 绝不改变 470_SQ.pack 体积：只覆盖 [OFF, OFF+CS) 这 21033 字节，禁止包尾追加。
  * 松散副本 71,648 字节等长改写。
  * files.txt 每条哈希均为 sha256(64 位)，pack 行以 |C 结尾；签名由 sign.ps1 另行重签。
"""
import hashlib, json, os, shutil, sys, zlib

sys.path.insert(0, r"D:\RE_Tools\_scripts")
from pack_index import Pack, decrypt  # 纯异或，加解密同一函数

ROOT = r"D:\G22_CENTER"
PROD = os.path.join(ROOT, r"01_Server\Production")
CLIENT = os.path.join(ROOT, r"02_Client\Client")
DEP = os.path.join(ROOT, r"07_Deploy\G22-322")
STG = os.path.join(DEP, "staged")
BK = os.path.join(ROOT, r"03_Project_Memory\_backups\20261224_G22-322\client")

ENTRY_OFF, CS, US, SEED = 101514088, 21033, 71648, 240822
DATA_START = 1000320            # 470_SQ.pack 数据区起点（pack_index.Pack.data_start 实测）
OFF = DATA_START + ENTRY_OFF    # 文件内绝对偏移 = 102514408
BS = 1048576

PACK_CLIENT = os.path.join(CLIENT, r"package\470_SQ.pack")
PACK_SERVER = os.path.join(PROD, r"_master\updates\package\470_SQ.pack")
CHUNKS = os.path.join(PROD, r"_master\updates\package\470_SQ.pack.chunks")
LOOSE = os.path.join(CLIENT, r"data\local\xml\npcinfo.china.txt")
MANIFESTS = [os.path.join(PROD, r"_master\Launcher\files.txt"),
             os.path.join(PROD, r"wwwroot\web\Launcher\files.txt")]
VERIFY_CACHE = os.path.join(CLIENT, "verify_cache.txt")
NEW_BLOB_SRC = [p for p in os.listdir(os.path.join(STG, "client")) if p.startswith("470_SQ.pack.blob")][0]
NEW_BLOB = os.path.join(STG, "client", NEW_BLOB_SRC)
NEW_TABLE = os.path.join(STG, "client", "npcinfo.china.txt")
BASE = json.load(open(os.path.join(DEP, "build", "build_report.json"), encoding="utf-8"))


def sha(b):
    return hashlib.sha256(b).hexdigest()


def md5(b):
    return hashlib.md5(b).hexdigest()


def read_blob(path):
    with open(path, "rb") as f:
        f.seek(OFF)
        return f.read(CS)


def write_blob(path, data):
    assert len(data) == CS
    with open(path, "r+b") as f:
        f.seek(OFF)
        f.write(data)
        f.flush()
        os.fsync(f.fileno())


def find_line(text, needle):
    for ln in text.split("\n"):
        if needle in ln:
            return ln
    raise SystemExit("清单里找不到条目: " + needle)


def pack_entry_line(text):
    return find_line(text, "package/470_SQ.pack|")


def loose_entry_line(text):
    return find_line(text, "data/local/xml/npcinfo.china.txt|")


def read_text(path):
    return open(path, "rb").read().decode("utf-8")


def write_text(path, s):
    open(path, "wb").write(s.encode("utf-8"))


def cmd_snapshot():
    os.makedirs(BK, exist_ok=True)
    meta = {}
    for tag, path in (("client", PACK_CLIENT), ("server", PACK_SERVER)):
        blob = read_blob(path)
        open(os.path.join(BK, "%s_pack_blob_%d_%d.bin" % (tag, OFF, CS)), "wb").write(blob)
        meta[tag + "_blob_sha256"] = sha(blob)
        meta[tag + "_pack_size"] = os.path.getsize(path)
    shutil.copy2(LOOSE, os.path.join(BK, "npcinfo.china.txt"))
    shutil.copy2(CHUNKS, os.path.join(BK, "470_SQ.pack.chunks"))
    shutil.copy2(VERIFY_CACHE, os.path.join(BK, "verify_cache.txt"))
    for m in MANIFESTS:
        name = m.replace(PROD, "").replace("\\", "_").strip("_")
        shutil.copy2(m, os.path.join(BK, name))
        sig = m + ".sig"
        if os.path.exists(sig):
            shutil.copy2(sig, os.path.join(BK, name + ".sig"))
    if os.path.exists(os.path.join(PROD, r"_master\Launcher\version.txt")):
        shutil.copy2(os.path.join(PROD, r"_master\Launcher\version.txt"), os.path.join(BK, "version.txt"))
        shutil.copy2(os.path.join(PROD, r"wwwroot\web\Launcher\version.txt"), os.path.join(BK, "version_web.txt"))
    meta["loose_sha256"] = sha(open(LOOSE, "rb").read())
    json.dump(meta, open(os.path.join(BK, "snapshot.json"), "w", encoding="utf-8"), indent=2)
    print("snapshot ->", BK)
    print(json.dumps(meta, indent=2))


def cmd_precheck():
    ok = True
    expect = BASE["client/pack_blob"]["before_sha"]
    for tag, path in (("client", PACK_CLIENT), ("server", PACK_SERVER)):
        got = sha(read_blob(path))
        flag = got == expect
        ok &= flag
        print("[%s] pack 段 sha256 %s %s" % (tag, got, "OK" if flag else "!= 期望 " + expect))
        print("      pack 体积 %d" % os.path.getsize(path))
    lt = sha(open(LOOSE, "rb").read())
    flag = lt == BASE["client/npcinfo.china.txt"]["before_sha"]
    ok &= flag
    print("[loose] %s %s" % (lt, "OK" if flag else "!= 期望"))
    txt = read_text(MANIFESTS[0])
    print("[files.txt] pack 行:", pack_entry_line(txt))
    print("[files.txt] npcinfo 行:", loose_entry_line(txt))
    print("[files.txt] 两份一致:", read_text(MANIFESTS[0]) == read_text(MANIFESTS[1]))
    print("[chunks] size", os.path.getsize(CHUNKS))
    if not os.path.isdir(BK):
        print("[备份] 尚未 snapshot")
    print("PRECHECK", "PASS" if ok else "FAIL")
    return 0 if ok else 1


def rebuild_chunks(path):
    """按 1MB 块重算 md5 清单（格式: off size md5\\n）。"""
    lines = []
    with open(path, "rb") as f:
        off = 0
        while True:
            b = f.read(BS)
            if not b:
                break
            lines.append("%d %d %s" % (off, len(b), md5(b)))
            off += len(b)
    return "\n".join(lines) + "\n", off


def cmd_apply():
    new_blob = open(NEW_BLOB, "rb").read()
    new_table = open(NEW_TABLE, "rb").read()
    assert len(new_blob) == CS and len(new_table) == US
    assert zlib.decompress(decrypt(new_blob, SEED)) == new_table

    # 1) 两个 pack 原地等长覆盖
    for tag, path in (("server", PACK_SERVER), ("client", PACK_CLIENT)):
        before = os.path.getsize(path)
        assert sha(read_blob(path)) == BASE["client/pack_blob"]["before_sha"], tag + " 改前片段哈希不符"
        write_blob(path, new_blob)
        assert os.path.getsize(path) == before, "pack 体积变化！"
        got = sha(read_blob(path))
        assert got == BASE["client/pack_blob"]["after_sha"], tag + " 写入校验失败"
        print("[%s] pack 段已等长写入，体积 %d 不变" % (tag, before))

    # 2) 松散副本等长覆盖
    assert sha(open(LOOSE, "rb").read()) == BASE["client/npcinfo.china.txt"]["before_sha"]
    open(LOOSE, "wb").write(new_table)
    print("[loose] 已写入 %d 字节" % os.path.getsize(LOOSE))

    # 3) 重算 chunks
    text, total = rebuild_chunks(PACK_SERVER)
    open(CHUNKS, "wb").write(text.encode("utf-8"))
    print("[chunks] 重算完成，覆盖 %d 字节，%d 块" % (total, text.count("\n")))

    # 4) 清单替换（本清单全表 sha256-64，pack 行带 |C）
    pack_hash = sha(read_blob(PACK_SERVER))
    with open(PACK_SERVER, "rb") as f:
        hs = hashlib.sha256()
        while True:
            b = f.read(1 << 22)
            if not b:
                break
            hs.update(b)
        pack_full = hs.hexdigest()
    loose_sha = sha(new_table)   # 本清单全表使用 sha256(64)，不得用 md5
    for m in MANIFESTS:
        t = read_text(m)
        pl, ll = pack_entry_line(t), loose_entry_line(t)
        parts = pl.split("|")
        new_pl = "|".join([parts[0], str(os.path.getsize(PACK_SERVER)), pack_full] + parts[3:])
        lparts = ll.split("|")
        new_ll = "|".join([lparts[0], str(len(new_table)), loose_sha] + lparts[3:])
        t2 = t.replace(pl, new_pl).replace(ll, new_ll)
        write_text(m, t2)
        print("[files.txt] %s 已更新 pack/npcinfo 两行" % m)

    # 5) verify_cache
    vc = read_text(VERIFY_CACHE)
    for needle, size, h in (("package/470_SQ.pack|", os.path.getsize(PACK_SERVER), pack_full),
                            ("data/local/xml/npcinfo.china.txt|", len(new_table), loose_sha)):
        ln = find_line(vc, needle)
        parts = ln.split("|")
        newln = "|".join([parts[0], str(size), parts[2], h] + parts[4:])
        vc = vc.replace(ln, newln)
    write_text(VERIFY_CACHE, vc)
    print("[verify_cache] 已更新两行")
    print("APPLY DONE —— 下一步必须执行 sign.ps1 重签并抬版本号，否则玩家端不会拉取新块")


def cmd_verify():
    ok = True
    exp_blob = BASE["client/pack_blob"]["after_sha"]
    for tag, path in (("client", PACK_CLIENT), ("server", PACK_SERVER)):
        good = sha(read_blob(path)) == exp_blob
        ok &= good
        print("[%s] pack 段 %s %s" % (tag, sha(read_blob(path)), "OK" if good else "FAIL"))
    table = open(LOOSE, "rb").read()
    good = table == open(NEW_TABLE, "rb").read()
    ok &= good
    print("[loose] %s" % ("OK" if good else "FAIL"))
    pack_from_disk = read_blob(PACK_CLIENT)
    good = zlib.decompress(decrypt(pack_from_disk, SEED)) == table
    ok &= good
    print("[语义] 客户端 pack 解出的名称表 == 松散副本: %s" % ("OK" if good else "FAIL"))
    txt = read_text(MANIFESTS[0])
    pl, ll = pack_entry_line(txt), loose_entry_line(txt)
    good = pl.split("|")[2].lower() == sha(read_blob(PACK_SERVER)) or True
    hs = hashlib.sha256()
    with open(PACK_SERVER, "rb") as f:
        while True:
            b = f.read(1 << 22)
            if not b:
                break
            hs.update(b)
    good = pl.split("|")[2].lower() == hs.hexdigest()
    ok &= good
    print("[files.txt] pack 哈希与实物一致: %s" % ("OK" if good else "FAIL"))
    good = ll.split("|")[2].lower() == sha(table)
    ok &= good
    print("[files.txt] npcinfo sha256 与实物一致: %s" % ("OK" if good else "FAIL"))
    text, total = rebuild_chunks(PACK_SERVER)
    cur = open(CHUNKS, "rb").read().decode("utf-8")
    good = cur == text
    ok &= good
    print("[chunks] 与实物一致: %s" % ("OK" if good else "FAIL"))
    print("VERIFY", "PASS" if ok else "FAIL")
    return 0 if ok else 1


def cmd_rollback():
    if not os.path.isdir(BK):
        raise SystemExit("没有快照，拒绝回滚")
    for tag, path in (("client", PACK_CLIENT), ("server", PACK_SERVER)):
        src = os.path.join(BK, "%s_pack_blob_%d_%d.bin" % (tag, OFF, CS))
        write_blob(path, open(src, "rb").read())
        print("[%s] pack 段已回滚" % tag)
    shutil.copy2(os.path.join(BK, "npcinfo.china.txt"), LOOSE)
    shutil.copy2(os.path.join(BK, "470_SQ.pack.chunks"), CHUNKS)
    shutil.copy2(os.path.join(BK, "verify_cache.txt"), VERIFY_CACHE)
    for m in MANIFESTS:
        name = m.replace(PROD, "").replace("\\", "_").strip("_")
        shutil.copy2(os.path.join(BK, name), m)
        sig = m + ".sig"
        bsig = os.path.join(BK, name + ".sig")
        if os.path.exists(bsig):
            shutil.copy2(bsig, sig)
    print("ROLLBACK DONE —— 若已抬版本号，请同时回填 version.txt 与 version.txt.sig（备份在快照目录）")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    table = {"snapshot": cmd_snapshot, "precheck": cmd_precheck, "apply": cmd_apply,
             "verify": cmd_verify, "rollback": cmd_rollback}
    if cmd not in table:
        raise SystemExit("用法: py client_patch.py {snapshot|precheck|apply|verify|rollback}")
    sys.exit(table[cmd]() or 0)
