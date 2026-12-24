# -*- coding: utf-8 -*-
"""G22-322 离线构建脚本：生成 staged 服务端两份 XML + 客户端名称表与 pack 等长补丁块。
只写 07_Deploy\G22-322\staged 与 build 目录，绝不触碰生产文件。
"""
import hashlib, json, os, re, sys, zlib

sys.path.insert(0, r"D:\RE_Tools\_scripts")
from pack_index import Pack, decrypt  # 纯异或，encrypt == decrypt

ROOT = r"D:\G22_CENTER"
DEP = os.path.join(ROOT, r"07_Deploy\G22-322")
STG = os.path.join(DEP, "staged")
BUILD = os.path.join(DEP, "build")
PROD = os.path.join(ROOT, r"01_Server\Production")
CLIENT = os.path.join(ROOT, r"02_Client\Client")
PACK = os.path.join(CLIENT, r"package\470_SQ.pack")
LOOSE = os.path.join(CLIENT, r"data\local\xml\npcinfo.china.txt")

# pack 内 local\xml\npcinfo.china.txt 条目
ENTRY = dict(off=101514088, cs=21033, us=71648, seed=240822, isc=1)
# 改名方案：把「无人引用」的键 469（村民×8 重复键之一）值改为「莱恩」
KEY, OLDVAL, NEWVAL = "469", "村民", "莱恩"
# 等长压缩方案（离线搜索得到）：level 8 / memLevel 9 / 两处分段 SYNC_FLUSH
COMP = dict(level=8, memLevel=9, splits=[18598, 45838])

NEW_XINSHOU = (
    '<npc name="_xinshou" feature="gfDramaIria">\r\n'
    '\t\t\t<base race="10002" title="0" />\r\n'
    '\t\t\t<pos region="1" x="13240" y="38398" dir="0" />\r\n'
    '\t\t\t<scale height="1.02" fat="1" upper="1" lower="1" />\r\n'
    '\t\t\t<face id="4900" skincolor="15" eyetype="15" eyecolor="47" mouthtype="0" />\r\n'
    '\t\t\t<hair id="4021" color="00A64742" />\r\n'
    '\t\t\t<extra c1="808080" c2="808080" c3="808080" />\r\n'
    '\t\t\t<items>\r\n'
    '\t\t\t\t<item id="15057" pocket="5" x="0" y="0" figure="0" bundle="0" col1="D4D0D6" col2="535556" col3="393839" />\r\n'
    '\t\t\t\t<item id="17066" pocket="7" x="0" y="0" figure="0" bundle="0" col1="535556" col2="EEE9ED" col3="EEE9ED" />\r\n'
    '\t\t\t\t<item id="18391" pocket="8" x="0" y="0" figure="0" bundle="0" col1="000000" col2="A861AA" col3="74B4FF" />\r\n'
    '\t\t\t</items>\r\n'
    '\t\t</npc>'
)


def sha(b):
    return hashlib.sha256(b).hexdigest()


def read_u16(path):
    b = open(path, "rb").read()
    assert b[:2] == b"\xff\xfe", "非 UTF-16LE+BOM: " + path
    return b, b[2:].decode("utf-16-le")


def write_u16(path, bom, text):
    open(path, "wb").write(bom + text.encode("utf-16-le"))


def build_npcinfo(src, dst):
    raw, t = read_u16(src)
    old = '<NpcInfo ID="7303" GeneralName="xinshou" LocalName="莱恩" DisplayNameType="all" Town="Variable" />'
    new = ('<NpcInfo ID="7303" GeneralName="xinshou" LocalName="_LT[xml.npcinfo.%s]" '
           'DisplayNameType="name_only" Town="Variable" />' % KEY)
    assert t.count(old) == 1, "NpcInfo 7303 行不唯一/不匹配: %s (%d)" % (src, t.count(old))
    t2 = t.replace(old, new)
    write_u16(dst, raw[:2], t2)
    return old, new


def build_npcxml(src, dst):
    raw, t = read_u16(src)
    i = t.find('name="_xinshou"')
    assert i > 0, "未找到 _xinshou"
    s = t.rfind("<npc ", 0, i)
    e = t.find("</npc>", i) + len("</npc>")
    old_block = t[s:e]
    assert 'race="10001"' in old_block, "改前 race 不是 10001，拒绝按预案修改"
    t2 = t[:s] + NEW_XINSHOU + t[e:]
    write_u16(dst, raw[:2], t2)
    return old_block, NEW_XINSHOU


def comp_table(data):
    co = zlib.compressobj(COMP["level"], zlib.DEFLATED, 15, COMP["memLevel"], 0)
    out, prev = b"", 0
    for sp in COMP["splits"]:
        out += co.compress(data[prev:sp]) + co.flush(zlib.Z_SYNC_FLUSH)
        prev = sp
    out += co.compress(data[prev:]) + co.flush(zlib.Z_FINISH)
    return out


def main():
    report = {}
    # ---------- 服务端 ----------
    for srv, tag in ((r"GameServer64_ch1", "CH1"), (r"GameServer64_house", "HOUSE")):
        base = os.path.join(PROD, srv, "data", "db")
        out = os.path.join(STG, tag)
        os.makedirs(out, exist_ok=True)
        o1 = build_npcinfo(os.path.join(base, "NpcInfo.xml"), os.path.join(out, "NpcInfo.xml"))
        o2 = build_npcxml(os.path.join(base, "NPC.xml"), os.path.join(out, "NPC.xml"))
        for n in ("NpcInfo.xml", "NPC.xml"):
            sp, dp = os.path.join(base, n), os.path.join(out, n)
            report["%s/%s" % (tag, n)] = dict(
                before_sha=sha(open(sp, "rb").read()), after_sha=sha(open(dp, "rb").read()),
                before_size=os.path.getsize(sp), after_size=os.path.getsize(dp))

    # ---------- 客户端名称表 ----------
    p = Pack(PACK)
    e = [x for x in p.entries() if x[0].lower().endswith("npcinfo.china.txt")][0]
    assert (e[3], e[4], e[5], e[6]) == (ENTRY["off"], ENTRY["cs"], ENTRY["us"], ENTRY["isc"]), "pack 条目元数据变化: %r" % (e,)
    p.mm.seek(p.data_start + ENTRY["off"])
    raw_blob = p.mm.read(ENTRY["cs"])
    cur_table = zlib.decompress(decrypt(raw_blob, ENTRY["seed"]))
    assert len(cur_table) == ENTRY["us"], "解出长度异常"
    assert cur_table == open(LOOSE, "rb").read(), "pack 内名称表与松散副本不一致，拒绝继续"

    text = cur_table.decode("utf-16-le")
    old_line, new_line = "\r\n%s\t%s\r\n" % (KEY, OLDVAL), "\r\n%s\t%s\r\n" % (KEY, NEWVAL)
    assert text.count(old_line) == 1, "目标行不唯一"
    new_table = text.replace(old_line, new_line).encode("utf-16-le")
    assert len(new_table) == len(cur_table) == ENTRY["us"]

    blob = comp_table(new_table)
    assert len(blob) == ENTRY["cs"], "压缩后长度 %d != %d" % (len(blob), ENTRY["cs"])
    assert zlib.decompress(blob) == new_table, "自解压校验失败"
    enc = decrypt(blob, ENTRY["seed"])

    cdir = os.path.join(STG, "client")
    os.makedirs(cdir, exist_ok=True)
    open(os.path.join(cdir, "npcinfo.china.txt"), "wb").write(new_table)
    open(os.path.join(cdir, "470_SQ.pack.blob_off%d.cs%d.bin" % (ENTRY["off"], ENTRY["cs"])), "wb").write(enc)
    open(os.path.join(BUILD, "orig_blob.bin"), "wb").write(raw_blob)
    report["client/pack_blob"] = dict(off=ENTRY["off"], cs=ENTRY["cs"], before_sha=sha(raw_blob), after_sha=sha(enc))
    report["client/npcinfo.china.txt"] = dict(before_sha=sha(cur_table), after_sha=sha(new_table),
                                              before_size=len(cur_table), after_size=len(new_table))
    report["client/table_change"] = dict(key=KEY, old=OLDVAL, new=NEWVAL,
                                         dict_line="%s\t%s -> %s\t%s" % (KEY, OLDVAL, KEY, NEWVAL))

    # 受影响 1MB 块（chunks 只需该块变化）
    BS = 1048576
    blk = ENTRY["off"] // BS
    report["client/pack_block"] = dict(index=blk, start=blk * BS, size=BS,
                                       md5_new=hashlib.md5(enc).hexdigest())

    json.dump(report, open(os.path.join(BUILD, "build_report.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=2)

    for k, v in report.items():
        print(k, "->", v)


if __name__ == "__main__":
    main()
