# -*- coding: utf-8 -*-
"""在 GameSystemD64.dll 的 .text 里找 常量 5000 后紧跟 call 的位置。"""
import pefile
from capstone import *

P = r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
pe = pefile.PE(P, fast_load=True)
image_base = pe.OPTIONAL_HEADER.ImageBase

for sec in pe.sections:
    name = sec.Name.rstrip(b"\x00").decode()
    if name == ".text":
        VA = image_base + sec.VirtualAddress
        raw = sec.get_data()
        break

md = Cs(CS_ARCH_X86, CS_MODE_64)
md.detail = True

found = []
insn_list = []
start = 0
count = 0
for insn in md.disasm(raw, VA):
    count += 1
    insn_list.append(insn)
    if len(insn_list) > 3000:
        insn_list = insn_list[-3000:]

# 第二遍：扫描 5000 常量
hits = []
for idx, insn in enumerate(insn_list):
    imm_hit = False
    if insn.mnemonic == "mov" and len(insn.operands) == 2:
        op = insn.operands[1]
        if op.type == CS_OP_IMM and op.imm == 5000:
            imm_hit = True
    elif insn.mnemonic == "push":
        op = insn.operands[0]
        if op.type == CS_OP_IMM and op.imm == 5000:
            imm_hit = True
    elif insn.mnemonic in ("mov", "lea") and len(insn.operands) == 2:
        op = insn.operands[1]
        if op.type == CS_OP_IMM and op.imm == 5000:
            imm_hit = True
    if imm_hit:
        nxt = insn_list[idx+1: idx+31]
        near_call = None
        for k, n in enumerate(nxt):
            if n.mnemonic == "call":
                near_call = (k, n)
                break
            if n.mnemonic in ("ret", "jmp") and k > 12:
                break
        if near_call:
            hits.append((insn.address, insn.mnemonic + " " + insn.op_str, near_call[0], near_call[1].address, near_call[1].op_str))

print("总指令 %d，含 5000 且 30 条内 call 的 %d 处" % (count, len(hits)))
for a, txt, k, ca, cop in hits[:60]:
    print("  0x%x  %-28s  +%d条 call 0x%x %s" % (a, txt, k, ca, cop))

