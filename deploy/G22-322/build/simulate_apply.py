# -*- coding: utf-8 -*-
"""G22-322 离线仿真：在不碰生产文件的前提下，用临时副本完整跑一遍落盘与校验。
产物：build/simulate_report.json（E1 静态证据）
"""
import hashlib, json, os, shutil, sys, zlib

sys.path.insert(0, r"D:\RE_Tools\_scripts")
from pack_index import Pack, decrypt

DEP = r"D:\G22_CENTER\07_Deploy\G22-322"
PROD = r"D:\G22_CENTER\01_Server\Production"
CLIENT = r"D:\G22_CENTER\02_Client\Client"
OFF, CS, US, SEED = 102514408, 21033, 71648, 240822
TMP = os.path.join(DEP, "build", "_sim_tmp")
NEW_BLOB = os.path.join(DEP, "staged", "client", "470_SQ.pack.blob_off101514088.cs21033.bin")
NEW_TABLE = os.path.join(DEP, "staged", "client", "npcinfo.china.txt")
MANIFEST = os.path.join(PROD, r"_master\Launcher\files.txt")


def sha(b):
    return hashlib.sha256(b).hexdigest()


def main():
    os.makedirs(TMP, exist_ok=True)
    rep = {}
    src = os.path.join(CLIENT, r"package\470_SQ.pack")
    dst = os.path.join(TMP, "470_SQ.pack")
    shutil.copyfile(src, dst)
    size0 = os.path.getsize(dst)
    with open(dst, "r+b") as f:
        f.seek(OFF)
        f.write(open(NEW_BLOB, "rb").read())
    size1 = os.path.getsize(dst)
    rep["pack_size_before"] = size0
    rep["pack_size_after"] = size1
    rep["pack_size_unchanged"] = size0 == size1

    # 用真实 pack 解析器读回条目，确认真能解出新名称表
    p = Pack(dst)
    e = [x for x in p.entries() if x[0].lower().endswith("npcinfo.china.txt")][0]
    rep["entry_meta"] = list(e[3:])
    p.mm.seek(p.data_start + e[3])
    table = zlib.decompress(decrypt(p.mm.read(e[4]), e[2]))
    rep["decoded_len"] = len(table)
    rep["decoded_equals_staged"] = table == open(NEW_TABLE, "rb").read()
    rep["decoded_has_lai_en"] = "469\t莱恩".encode("utf-16-le") in table
    rep["decoded_has_cunmin_at_469"] = "469\t村民".encode("utf-16-le") in table

    # 逐字节核对：改动是否严格落在 [OFF, OFF+CS) 之内
    first = last = None
    with open(src, "rb") as a, open(dst, "rb") as b:
        pos = 0
        while True:
            ba, bb = a.read(1 << 22), b.read(1 << 22)
            if not ba:
                break
            if ba != bb:
                for i in range(len(ba)):
                    if ba[i] != bb[i]:
                        if first is None:
                            first = pos + i
                        last = pos + i
            pos += len(ba)
    rep["diff_first_offset"] = first
    rep["diff_last_offset"] = last
    rep["diff_within_patched_range"] = (first is not None and first >= OFF and last < OFF + CS)

    # chunks 差异：只有 1 个 1MB 块变化
    BS = 1048576
    diff_blocks = []
    with open(src, "rb") as a, open(dst, "rb") as b:
        off = 0
        while True:
            ba, bb = a.read(BS), b.read(BS)
            if not ba:
                break
            if ba != bb:
                diff_blocks.append(off // BS)
            off += len(ba)
    rep["changed_1mb_blocks"] = diff_blocks
    rep["new_pack_sha256"] = sha_big(dst)

    # 清单等长替换演练
    t = open(MANIFEST, "rb").read().decode("utf-8")
    old_line = [l for l in t.split("\n") if l.startswith("package/470_SQ.pack|")][0]
    new_line = "|".join([old_line.split("|")[0], str(size1), rep["new_pack_sha256"], old_line.split("|")[3]])
    rep["manifest_line_len_unchanged"] = len(old_line) == len(new_line)
    rep["manifest_old_line"] = old_line
    rep["manifest_new_line"] = new_line

    shutil.rmtree(TMP, ignore_errors=True)
    json.dump(rep, open(os.path.join(DEP, "build", "simulate_report.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=2)
    for k, v in rep.items():
        print(k, "=", v)


def sha_big(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while True:
            b = f.read(1 << 22)
            if not b:
                break
            h.update(b)
    return h.hexdigest()


if __name__ == "__main__":
    main()
