# -*- coding: utf-8 -*-
"""G22-358 构建：把 ItemDB.china.txt 里键 48640（伊维卡的结晶珠 说明）的韩文值
等位置替换为中文译文，产出 staged 文件，并做字节级自检。

设计原则：
1. 只做“单段字节替换”，不重写整个文件 —— 保证换行符、BOM、键顺序、其余 98,342 行零改动。
2. 结果必须满足：行数不变、键序列不变、除 48640 一行外逐行逐字节全等。
3. 不写生产、不写更新站；只写本目录下 staged 文件。

用法：
  py build358.py --src <源文件> --out <输出文件> [--value <中文说明>]
"""
import argparse, hashlib, io, os, sys

KEY = "48640"
# 韩文原文（官方）：이웨카의 빛과 마나를 듬뿍 머금은 수정 구슬. 이 수정 구슬을 깰 때 응축되어있던 신비한 힘의 효과로 인해 무엇인가로 변한다고 한다.
OLD_KO = ("이웨카의 빛과 마나를 듬뿍 머금은 수정 구슬. 이 수정 구슬을 깰 때 "
          "응축되어있던 신비한 힘의 효과로 인해 무엇인가로 변한다고 한다.")
DEFAULT_CN = "蕴含着伊维卡之光与充沛魔力的结晶珠。据说打碎这颗结晶珠时，其中凝聚的神秘力量会使其变成某种东西。"


def sha256b(b):
    return hashlib.sha256(b).hexdigest().upper()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--value", default=DEFAULT_CN)
    a = ap.parse_args()

    raw = open(a.src, "rb").read()
    print("源文件: %s" % a.src)
    print("  字节: %d  sha256: %s" % (len(raw), sha256b(raw)))

    # 1) 定位旧行（键 + TAB + 韩文值），并探测该行使用的行尾
    needle = (KEY + "\t" + OLD_KO).encode("utf-8")
    pos = raw.find(needle)
    if pos < 0:
        print("!! 未找到目标行（旧值不是预期的韩文），中止")
        return 2
    if raw.find(needle, pos + 1) >= 0:
        print("!! 目标行出现多次，中止（不允许歧义替换）")
        return 3
    tail = raw[pos + len(needle): pos + len(needle) + 2]
    if tail[:2] == b"\r\n":
        eol = b"\r\n"
    elif tail[:1] == b"\n":
        eol = b"\n"
    elif tail[:1] == b"\r":
        eol = b"\r"
    else:
        print("!! 目标行末尾不是换行符，结构异常，中止")
        return 4
    print("  目标行偏移: %d（0x%X）  旧值字节: %d  行尾: %r" % (pos, pos, len(OLD_KO.encode("utf-8")), eol))

    # 2) 校验：本文件里该键只出现一次（键前缀 48640\t）
    if raw.count((KEY + "\t").encode("utf-8")) != 1:
        print("!! 键 %s 出现次数 != 1，中止" % KEY)
        return 5

    new_val = a.value
    if "\t" in new_val or "\n" in new_val or "\r" in new_val:
        print("!! 新值含制表符/换行，会破坏表结构，中止")
        return 6
    new_bytes = new_val.encode("utf-8")

    # 3) 单段替换（旧值 -> 新值），前后缀原样保留
    head = raw[:pos + len(KEY) + 1]
    tailb = raw[pos + len(needle):]
    out = head + new_bytes + tailb

    open(a.out, "wb").write(out)
    print("输出: %s" % a.out)
    print("  字节: %d（原 %d，差 %+d）  sha256: %s" % (len(out), len(raw), len(out) - len(raw), sha256b(out)))

    # 4) 自检：逐行比对，必须只有 1 行不同，且行数/键序完全一致
    def lines(b):
        return b.split(b"\r\n") if b"\r\n" in b else b.split(b"\n")
    lo, ln = lines(raw), lines(out)
    print("  行数: 原 %d / 新 %d  %s" % (len(lo), len(ln), "一致" if len(lo) == len(ln) else "不一致!"))
    diff = [i for i in range(min(len(lo), len(ln))) if lo[i] != ln[i]]
    print("  差异行数: %d" % len(diff))
    for i in diff:
        print("    L%d 旧: %s" % (i + 1, lo[i].decode("utf-8", "replace")))
        print("    L%d 新: %s" % (i + 1, ln[i].decode("utf-8", "replace")))
    keys_o = [x.split(b"\t", 1)[0] for x in lo if b"\t" in x]
    keys_n = [x.split(b"\t", 1)[0] for x in ln if b"\t" in x]
    print("  键序列: 原 %d / 新 %d  %s" % (len(keys_o), len(keys_n), "完全一致" if keys_o == keys_n else "不一致!"))
    print("  BOM: 原 %r / 新 %r" % (raw[:3], out[:3]))
    ok = (len(diff) == 1 and len(lo) == len(ln) and keys_o == keys_n
          and raw[:3] == out[:3] and sha256b(raw) != sha256b(out))
    print("SELF-CHECK: %s" % ("PASS" if ok else "FAIL"))
    return 0 if ok else 7


if __name__ == "__main__":
    sys.exit(main())
