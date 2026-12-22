# -*- coding: utf-8 -*-
import pefile, capstone, re
from capstone import Cs, CS_ARCH_X86, CS_MODE_64
from capstone.x86 import X86_OP_MEM, X86_OP_IMM, X86_REG_RIP

P = r'D:\g22\_newshop\server\GameServer64_ch1\ChinaPTC\server\UserNotify(x64).dll'
pe = pefile.PE(P, fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_IMPORT']])
IB = pe.OPTIONAL_HEADER.ImageBase
secs = {s.Name.decode().strip('\x00'): s for s in pe.sections}

def read_rva(rva, n):
    for s in pe.sections:
        if s.VirtualAddress <= rva < s.VirtualAddress + max(s.Misc_VirtualSize, s.SizeOfRawData):
            off = rva - s.VirtualAddress
            data = pe.get_data(s.VirtualAddress + off, n)
            return data
    return b''

def cstr_at_va(va, maxn=200):
    rva = va - IB
    d = read_rva(rva, maxn)
    if not d: return None
    z = d.find(b'\x00')
    if z <= 0: return None
    try:
        return d[:z].decode('latin-1')
    except Exception:
        return None

# 目标 IAT
TARGETS = {0x18002A020: 'GetPrivateProfileIntA', 0x18002A028: 'GetPrivateProfileStringA',
           0x18002A030: 'GetModuleFileNameA'}

text = secs['.text']
tva = IB + text.VirtualAddress
tdata = pe.get_data(text.VirtualAddress, text.Misc_VirtualSize)
md = Cs(CS_ARCH_X86, CS_MODE_64); md.detail = True
insns = list(md.disasm(tdata, tva))
print('指令数 %d, 范围 0x%X-0x%X' % (len(insns), tva, tva+len(tdata)))

# 索引：地址 -> 序号
addr2idx = {i.address: k for k, i in enumerate(insns)}

def lea_target(ins):
    if len(ins.operands) >= 2 and ins.operands[1].type == X86_OP_MEM and ins.operands[1].mem.base == X86_REG_RIP:
        return ins.address + ins.size + ins.operands[1].mem.disp
    return None

calls = []
for k, ins in enumerate(insns):
    if ins.mnemonic == 'call' and len(ins.operands)==1:
        op = ins.operands[0]
        tgt = None
        if op.type == X86_OP_MEM and op.mem.base == X86_REG_RIP:
            tgt = lea_target(ins)
        elif op.type == X86_OP_IMM:
            tgt = op.imm
        if tgt in TARGETS:
            calls.append((k, ins.address, TARGETS[tgt]))

print('=== 对 INI API 的调用点 %d 处 ===' % len(calls))
ARGREGS = ['rcx','rdx','r8','r9']
for k, va, name in calls:
    print('\n--- %s @ 0x%X (指令#%d) ---' % (name, va, k))
    found = {}
    j = k-1
    steps = 0
    while j >= 0 and steps < 40 and len(found) < len(ARGREGS):
        ins = insns[j]; steps += 1
        mn = ins.mnemonic
        if mn in ('lea','mov') and len(ins.operands)==2 and ins.operands[0].type == 1:  # REG
            rn = ins.reg_name(ins.operands[0].reg)
            if rn in ARGREGS and rn not in found:
                op = ins.operands[1]
                val = None
                if mn == 'lea':
                    tv = lea_target(ins)
                    if tv is not None:
                        s = cstr_at_va(tv)
                        val = (tv, s)
                else:
                    if op.type == X86_OP_IMM:
                        val = ('imm', op.imm)
                    elif op.type == X86_OP_MEM and op.mem.base == X86_REG_RIP:
                        tv = lea_target(ins)
                        val = (tv, 'ptr->'+str(cstr_at_va(tv)) if tv else None)
                found[rn] = (ins.address, mn, val, ins.op_str)
        # 遇到其他 call 或跳转边界可停（保守：继续）
        j -= 1
    for r in ARGREGS:
        if r in found:
            a, mn, val, ops = found[r]
            print('   %-4s <- 0x%X  %s %s   => %s' % (r, a, mn, ops, val))
        else:
            print('   %-4s <- 未在附近 40 条内找到')
