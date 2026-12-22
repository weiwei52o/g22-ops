# -*- coding: utf-8 -*-
"""全量反汇编 .text（skipdata），找 imm=5000 后 20 条内出现 call 的位置。"""
import pefile
from capstone import *

P = r"D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll"
pe = pefile.PE(P, fast_load=True)
image_base = pe.OPTIONAL_HEADER.ImageBase

sec_text = None
for sec in pe.sections:
    name = sec.Name.rstrip(b"\x00").decode()
    if name == ".text":
        sec_text = sec
        break

VA = image_base + sec_text.VirtualAddress
raw = sec_text.get_data()
print("text VA=0x%x size=%d" % (VA, len(raw)))

md = Cs(CS_ARCH_X86, CS_MODE_64)
md.detail = True
md.skipdata = True

buf = []          # 最近指令环形
pending = []      # 未消费的 5000 标记 (buf_index)
hits = []
count = 0

for insn in md.disasm(raw, VA):
    count += 1
    idx = len(buf)
    buf.append(insn)
    if len(buf) > 40:
        drop = len(buf) - 40
        buf = buf[drop:]
        idx = len(buf) - 1
        pending = [p - drop for p in pending if p - drop >= 0]

    is5000 = False
    if insn.mnemonic in ("mov", "push", "movabs") and insn.operands:
        for op in insn.operands:
            if op.type == CS_OP_IMM and op.imm == 5000 and insn.mnemonic != "push":
                is5000 = True
            if op.type == CS_OP_IMM and op.imm == 5000 and insn.mnemonic == "push":
                is5000 = True
    if is5000:
        pending.append(idx)

    if insn.mnemonic == "call":
        for p in list(pending):
            if idx - p <= 20:
                seq = " | ".join("%s %s" % (i.mnemonic, i.op_str) for i in buf[p:idx+1])
                hits.append((buf[p].address, seq, insn.address, insn.op_str))
                pending.remove(p)

print("指令 %d 条, 候选 %d" % (count, len(hits)))
for a, seq, ca, cop in hits[:40]:
    print("\n@0x%x" % a)
    print("   ", seq[:260])
