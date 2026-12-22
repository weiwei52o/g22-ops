# -*- coding: utf-8 -*-
import pefile
from capstone import Cs, CS_ARCH_X86, CS_MODE_64
from capstone.x86 import X86_OP_MEM, X86_OP_IMM, X86_REG_RIP

P = r'D:\g22\_newshop\server\GameServer64_ch1\ChinaPTC\server\UserNotify(x64).dll'
pe = pefile.PE(P, fast_load=True)
IB = pe.OPTIONAL_HEADER.ImageBase
secs = {s.Name.decode().strip('\x00'): s for s in pe.sections}

def read_rva(rva, n):
    for s in pe.sections:
        if s.VirtualAddress <= rva < s.VirtualAddress + max(s.Misc_VirtualSize, s.SizeOfRawData):
            return pe.get_data(rva, n)
    return b''

def cstr_at_va(va, maxn=300):
    d = read_rva(va - IB, maxn)
    if not d: return None
    z = d.find(b'\x00')
    if z <= 0: return None
    try: return d[:z].decode('latin-1')
    except Exception: return None

text = secs['.text']
tva = IB + text.VirtualAddress
tdata = pe.get_data(text.VirtualAddress, text.Misc_VirtualSize)
md = Cs(CS_ARCH_X86, CS_MODE_64); md.detail = True
insns = [i for i in md.disasm(tdata, tva)]

def rip_tgt(ins, opi=0):
    if len(ins.operands) <= opi: return None
    op = ins.operands[opi]
    if op.type == X86_OP_MEM and op.mem.base == X86_REG_RIP:
        return ins.address + ins.size + op.mem.disp
    return None

LO, HI = 0x18000BD00, 0x18000C1C0
for ins in insns:
    if not (LO <= ins.address <= HI): continue
    note = ''
    for opi in range(len(ins.operands)):
        tv = rip_tgt(ins, opi)
        if tv:
            s = cstr_at_va(tv)
            if s and 0 < len(s) <= 120 and all(32 <= ord(c) < 127 for c in s):
                note += '   ; 0x%X = "%s"' % (tv, s)
            else:
                note += '   ; 0x%X' % tv
            break
    print('0x%X: %-42s%s' % (ins.address, ins.mnemonic + ' ' + ins.op_str, note))
