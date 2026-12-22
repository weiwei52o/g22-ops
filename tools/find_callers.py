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

def cstr_at_va(va, maxn=200):
    d = read_rva(va - IB, maxn)
    if not d: return None
    z = d.find(b'\x00')
    if z <= 0: return None
    try: return d[:z].decode('latin-1')
    except Exception: return None

text = secs['.text']; tva = IB + text.VirtualAddress
tdata = pe.get_data(text.VirtualAddress, text.Misc_VirtualSize)
md = Cs(CS_ARCH_X86, CS_MODE_64); md.detail = True
insns = [i for i in md.disasm(tdata, tva)]

TARGETS = {0x18000BDE0: 'GetIniInt', 0x18000BE40: 'GetIniStr'}
for k, ins in enumerate(insns):
    if ins.mnemonic == 'call' and ins.operands[0].type == X86_OP_IMM and ins.operands[0].imm in TARGETS:
        print('\n===== call %s @ 0x%X =====' % (TARGETS[ins.operands[0].imm], ins.address))
        for j in range(max(0,k-26), min(len(insns), k+4)):
            ii = insns[j]
            note = ''
            for opi in range(len(ii.operands)):
                op = ii.operands[opi]
                if op.type == X86_OP_MEM and op.mem.base == X86_REG_RIP:
                    tv = ii.address + ii.size + op.mem.disp
                    s = cstr_at_va(tv)
                    note = '   ; 0x%X "%s"' % (tv, s if s else '')
                    break
            print('  %s0x%X: %s' % ('>>' if j==k else '  ', ii.address, ii.mnemonic + ' ' + ii.op_str + note))
