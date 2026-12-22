# -*- coding: utf-8 -*-
import pefile, capstone
from capstone import Cs, CS_ARCH_X86, CS_MODE_64
from capstone.x86 import X86_OP_MEM, X86_OP_IMM, X86_OP_REG, X86_REG_RIP

P = r'D:\g22\_newshop\server\GameServer64_ch1\ChinaPTC\server\UserNotify(x64).dll'
pe = pefile.PE(P, fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_IMPORT']])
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

TARGETS = {0x18002A020:'GetPrivateProfileIntA', 0x18002A028:'GetPrivateProfileStringA', 0x18002A030:'GetModuleFileNameA'}
text = secs['.text']; tva = IB + text.VirtualAddress
tdata = pe.get_data(text.VirtualAddress, text.Misc_VirtualSize)
md = Cs(CS_ARCH_X86, CS_MODE_64); md.detail = True
insns = [i for i in md.disasm(tdata, tva)]
print('指令数', len(insns))

def rip_tgt(ins, opi=0):
    if len(ins.operands) <= opi: return None
    op = ins.operands[opi]
    if op.type == X86_OP_MEM and op.mem.base == X86_REG_RIP:
        return ins.address + ins.size + op.mem.disp
    return None

hits = []
for k, ins in enumerate(insns):
    tgt = None
    if ins.mnemonic == 'call':
        tgt = rip_tgt(ins, 0)
        if tgt is None and ins.operands[0].type == X86_OP_IMM:
            tgt = ins.operands[0].imm
    elif ins.mnemonic == 'mov' and len(ins.operands)==2 and ins.operands[0].type == X86_OP_REG:
        tgt = rip_tgt(ins, 1)
    if tgt in TARGETS:
        hits.append((k, ins, TARGETS[tgt]))

print('=== 命中 INI/ModuleFileName IAT 的指令 %d 处 ===' % len(hits))
for k, ins, name in hits:
    print('  0x%X  %-24s  %s' % (ins.address, name, ins.op_str))
