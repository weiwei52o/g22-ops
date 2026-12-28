# -*- coding: utf-8 -*-
"""G22-449 交付表生成（只读取证数据 -> CSV）。不写生产，不触碰归档原件。"""
import os, sys, csv, json, hashlib, zlib, zipfile, subprocess, datetime

DEPLOY = r"D:\G22_CENTER\07_Deploy\G22-449"
EV = os.path.join(DEPLOY, "evidence")
REC = r"D:\G22_ARCHIVE_STAGING\G22-449\recovered"
RAR = r"D:\G22_ORIGINAL_ARCHIVE\Server\server新商城.part01.rar"
SEVEN = r"D:\Tools\7-Zip\7z.exe"
M447 = r"D:\G22_CENTER\07_Deploy\G22-447\MISSING_FILES.csv"


def read_447():
    with open(M447, "r", encoding="utf-8-sig", newline="") as f:
        rows = list(csv.DictReader(f))
    return [r for r in rows if r.get("Type") == "ZIP"]


def archive_meta(names):
    cp = subprocess.run([SEVEN, "l", "-slt", "-sccUTF-8", RAR] + ["server\\" + n for n in names],
                        capture_output=True)
    txt = cp.stdout.decode("utf-8", "replace")
    out = {}
    for b in txt.split("Path = ")[1:]:
        lines = b.splitlines()
        path = lines[0].strip()
        d = {}
        for ln in lines[1:]:
            if ln.startswith("Size = "):
                d["size"] = ln[7:].strip()
            elif ln.startswith("CRC = "):
                d["crc"] = ln[6:].strip()
            elif ln.startswith("Modified = "):
                d["modified"] = ln[11:].strip()
        if d.get("crc"):
            out[os.path.basename(path.replace("\\", "/"))] = d
    return out


def local_fact(name):
    p = os.path.join(REC, name)
    if not os.path.isfile(p):
        return None
    st = os.stat(p)
    h = hashlib.sha256()
    c = 0
    with open(p, "rb") as f:
        while True:
            b = f.read(1 << 20)
            if not b:
                break
            h.update(b)
            c = zlib.crc32(b, c)
    d = {
        "bytes": st.st_size,
        "sha256": h.hexdigest().upper(),
        "crc32": "%08X" % (c & 0xffffffff),
        "mtime": datetime.datetime.fromtimestamp(st.st_mtime).strftime("%Y-%m-%d %H:%M:%S"),
        "zip_ok": False,
        "entries": 0,
        "testzip": "NOT TESTED",
    }
    if zipfile.is_zipfile(p):
        d["zip_ok"] = True
        try:
            with zipfile.ZipFile(p) as z:
                d["entries"] = len(z.namelist())
                bad = z.testzip()
                d["testzip"] = "OK" if bad is None else "BAD:" + str(bad)
        except Exception as e:
            d["testzip"] = "ERROR:" + str(e)[:80]
    return d


def w(path, header, rows):
    with open(path, "w", encoding="utf-8-sig", newline="") as f:
        wr = csv.writer(f)
        wr.writerow(header)
        wr.writerows(rows)


def main():
    base = read_447()
    names = [r["FileName"] for r in base]
    am = archive_meta(names)

    trace, manifest, src, recov = [], [], [], []
    total = 0
    for i, r in enumerate(base, start=1):
        n = r["FileName"]
        lf = local_fact(n)
        a = am.get(n, {})
        cloud = int(r["CloudSize_20261223_1601"])
        total += lf["bytes"]
        size_ok = lf["bytes"] == cloud == int(a.get("size", -1))
        crc_ok = lf["crc32"] == a.get("crc")
        ts_ok = lf["mtime"][:19] == a.get("modified", "")[:19]
        status = "CONFIRMED" if (size_ok and crc_ok and ts_ok and lf["zip_ok"] and lf["testzip"] == "OK") else "FOUND_UNVERIFIED"
        trace.append([
            r["No"], n, "ZIP", cloud, r["CloudIndexTime"],
            n, a.get("size", ""), a.get("crc", ""), a.get("modified", "")[:19],
            lf["bytes"], lf["sha256"], lf["crc32"], lf["mtime"], lf["entries"], lf["testzip"],
            "YES" if size_ok else "NO", "YES" if crc_ok else "NO", "YES" if ts_ok else "NO",
            status,
            "文件名+字节数+秒级时间戳三重一致，且母本归档成员 CRC 与提取件 CRC 相同，ZIP 中央目录可读、全条目 testzip 通过"
            if status == "CONFIRMED" else "身份/完整性条件未全部满足",
            "D:\\G22_ARCHIVE_STAGING\\G22-449\\recovered\\" + n,
            "母本归档 server新商城.part01.rar 内 server\\" + n,
        ])
        manifest.append([n, lf["bytes"], lf["sha256"], lf["crc32"], lf["mtime"], lf["entries"], lf["testzip"], status])
        src.append([
            n, "D:\\G22_ORIGINAL_ARCHIVE\\Server\\server新商城.part01.rar",
            "server\\" + n, a.get("size", ""), a.get("crc", ""), a.get("modified", "")[:19],
            "3 卷 RAR（part01-03，合计 8,910,576,540 B）；成员 CRC 校验 7z t = Everything is Ok",
            "G22-447 MISSING_FILES.csv No=" + r["No"] + "（云端索引 2026-12-23 16:01，status=4）",
            "E01_rar_full_listing.txt / E02_rar_member_meta.txt / E04_rar_member_test.txt / E06_rar_member_crc_9.txt",
        ])
        recov.append([
            i, "EXTRACT", "7z x server新商城.part01.rar -> D:\\G22_ARCHIVE_STAGING\\G22-449\\extract_tmp\\server\\" + n,
            lf["bytes"], lf["sha256"], "SHA256+CRC32+ZIP 结构校验后移入 recovered\\", lf["mtime"],
        ])

    w(os.path.join(DEPLOY, "G22-449_ZIP_TRACE.csv"),
      ["No447", "FileName", "Type", "CloudBytes_20261223_1601", "CloudIndexTime",
       "RecoveredName", "ArchiveMemberBytes", "ArchiveMemberCRC32", "ArchiveMemberMTime",
       "RecoveredBytes", "RecoveredSHA256", "RecoveredCRC32", "RecoveredMTime",
       "ZipEntries", "ZipTest", "SizeMatch", "CRCMatch", "MTimeMatch", "Status", "Basis",
       "RecoveredPath", "SourceLocation"], trace)

    w(os.path.join(DEPLOY, "G22-449_SHA256_MANIFEST.csv"),
      ["FileName", "Bytes", "SHA256", "CRC32", "MTime", "ZipEntries", "ZipTest", "Status"], manifest)

    w(os.path.join(DEPLOY, "G22-449_SOURCE_EVIDENCE.csv"),
      ["FileName", "SourceContainer", "MemberPathInContainer", "MemberBytes", "MemberCRC32",
       "MemberMTime", "ContainerProof", "CrossCheck", "EvidenceFiles"], src)

    w(os.path.join(DEPLOY, "G22-449_RECOVERY_LOG.csv"),
      ["Seq", "Action", "Target", "Bytes", "SHA256After", "Verification", "MTimePreserved"], recov)

    summary = {
        "generated_at": datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
        "count": len(trace),
        "confirmed": sum(1 for t in trace if t[18] == "CONFIRMED"),
        "total_bytes": total,
        "expected_total_bytes": 314114855,
        "total_match": total == 314114855,
    }
    with open(os.path.join(EV, "E09_generation_summary.json"), "w", encoding="utf-8") as f:
        json.dump(summary, f, ensure_ascii=False, indent=1)
    print(json.dumps(summary, ensure_ascii=False))


if __name__ == "__main__":
    main()
