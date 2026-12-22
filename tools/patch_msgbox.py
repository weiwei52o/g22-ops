# -*- coding: utf-8 -*-
"""在目标进程内屏蔽弹窗：
1) 把所有模块 IAT 中 user32 的 MessageBoxA/W 指向返回 1 的桩函数
2) 把 ESLD64 导出 AssertMessageBox/AssertMessageBoxOK 入口改成 mov eax,1; ret
用法: python patch_msgbox.py <pid>
"""
import ctypes, sys
from ctypes import wintypes

k32 = ctypes.WinDLL('kernel32', use_last_error=True)
k32.OpenProcess.restype = ctypes.c_void_p
k32.CreateToolhelp32Snapshot.restype = ctypes.c_void_p
k32.VirtualAllocEx.restype = ctypes.c_void_p
k32.VirtualAllocEx.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, wintypes.DWORD, wintypes.DWORD]
k32.ReadProcessMemory.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]
k32.WriteProcessMemory.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_char_p, ctypes.c_size_t, ctypes.POINTER(ctypes.c_size_t)]

PROCESS_ALL = 0x1F0FFF
MEM_COMMIT_RESERVE = 0x3000
PAGE_EXECUTE_READWRITE = 0x40
TH32CS_SNAPMODULE = 0x8 | 0x10

class MODULEENTRY32(ctypes.Structure):
    _fields_ = [('dwSize', wintypes.DWORD), ('th32ModuleID', wintypes.DWORD),
                ('th32ProcessID', wintypes.DWORD), ('GlblcntUsage', wintypes.DWORD),
                ('ProccntUsage', wintypes.DWORD), ('modBaseAddr', ctypes.c_void_p),
                ('modBaseSize', wintypes.DWORD), ('hModule', wintypes.HMODULE),
                ('szModule', ctypes.c_char * 256), ('szExePath', ctypes.c_char * 260)]

def open_proc(pid):
    h = k32.OpenProcess(PROCESS_ALL, False, pid)
    if not h:
        raise SystemExit('OpenProcess failed %d' % ctypes.get_last_error())
    return h

def read_mem(h, addr, size):
    buf = (ctypes.c_char * size)()
    got = ctypes.c_size_t(0)
    if not k32.ReadProcessMemory(h, ctypes.c_void_p(addr), buf, size, ctypes.byref(got)):
        return None
    return buf.raw

def write_mem(h, addr, data):
    got = ctypes.c_size_t(0)
    return bool(k32.WriteProcessMemory(h, ctypes.c_void_p(addr), ctypes.c_char_p(data), len(data), ctypes.byref(got)))

def modules(h, pid):
    snap = k32.CreateToolhelp32Snapshot(TH32CS_SNAPMODULE, pid)
    if not snap:
        raise SystemExit('snapshot failed %d' % ctypes.get_last_error())
    me = MODULEENTRY32()
    me.dwSize = ctypes.sizeof(MODULEENTRY32)
    out = []
    ok = k32.Module32First(snap, ctypes.byref(me))
    while ok:
        out.append((me.szModule.decode('latin1'), me.modBaseAddr, me.modBaseSize))
        me.dwSize = ctypes.sizeof(MODULEENTRY32)
        ok = k32.Module32Next(snap, ctypes.byref(me))
    k32.CloseHandle(snap)
    return out

def make_stub(h):
    addr = k32.VirtualAllocEx(h, None, 0x1000, MEM_COMMIT_RESERVE, PAGE_EXECUTE_READWRITE)
    if not addr:
        raise SystemExit('VirtualAllocEx failed')
    write_mem(h, addr, b'\xB8\x01\x00\x00\x00\xC3')  # mov eax,1 ; ret
    return addr

def patch_iat(h, base, modname, stub, targets):
    head = read_mem(h, base + 0x3C, 4)
    if not head:
        return 0
    lfanew = int.from_bytes(head, 'little')
    nth = read_mem(h, base + lfanew, 24)
    if not nth or nth[:4] != b'PE\x00\x00':
        return 0
    opt = lfanew + 24
    magic = int.from_bytes(read_mem(h, base + opt, 2), 'little')
    dd = opt + (112 if magic == 0x20b else 96)
    imp_rva = int.from_bytes(read_mem(h, base + dd + 8, 4), 'little')
    imp_size = int.from_bytes(read_mem(h, base + dd + 12, 4), 'little')
    if not imp_rva:
        return 0
    cnt = 0
    idx = 0
    while True:
        desc = read_mem(h, base + imp_rva + idx * 20, 20)
        if not desc or desc == b'\x00' * 20:
            break
        oft = int.from_bytes(desc[0:4], 'little')
        ft = int.from_bytes(desc[16:20], 'little')
        dllname = read_mem(h, base + int.from_bytes(desc[12:16], 'little'), 64)
        dll = (dllname or b'').split(b'\x00')[0].decode('latin1').lower()
        if dll in targets and ft:
            i = 0
            while True:
                thunk = read_mem(h, base + (oft or ft) + i * 8, 8)
                if not thunk or thunk == b'\x00' * 8:
                    break
                val = int.from_bytes(thunk, 'little')
                if not (val >> 63):
                    nm = read_mem(h, base + val + 2, 64) or b''
                    fn = nm.split(b'\x00')[0].decode('latin1')
                    if fn in targets[dll]:
                        if write_mem(h, base + ft + i * 8, stub.to_bytes(8, 'little')):
                            cnt += 1
                            print('  patched %s!%s @ %s' % (dll, fn, modname))
                i += 1
        idx += 1
    return cnt

def patch_export(h, base, modname, funcname):
    """把模块导出函数入口改成 mov eax,1; ret"""
    head = read_mem(h, base + 0x3C, 4)
    lfanew = int.from_bytes(head, 'little')
    opt = lfanew + 24
    magic = int.from_bytes(read_mem(h, base + opt, 2), 'little')
    dd = opt + (112 if magic == 0x20b else 96)
    exp_rva = int.from_bytes(read_mem(h, base + dd, 4), 'little')
    if not exp_rva:
        return False
    exp = read_mem(h, base + exp_rva, 40)
    n_names = int.from_bytes(exp[24:28], 'little')
    names_rva = int.from_bytes(exp[32:36], 'little')
    ords_rva = int.from_bytes(exp[36:40], 'little')
    funcs_rva = int.from_bytes(exp[28:32], 'little')
    for i in range(n_names):
        nr = int.from_bytes(read_mem(h, base + names_rva + i * 4, 4), 'little')
        nm = (read_mem(h, base + nr, 128) or b'').split(b'\x00')[0].decode('latin1')
        if nm == funcname:
            ordv = int.from_bytes(read_mem(h, base + ords_rva + i * 2, 2), 'little')
            frva = int.from_bytes(read_mem(h, base + funcs_rva + ordv * 4, 4), 'little')
            write_mem(h, base + frva, b'\xB8\x01\x00\x00\x00\xC3')
            print('  patched export %s!%s' % (modname, nm))
            return True
    return False

def main():
    pid = int(sys.argv[1])
    h = open_proc(pid)
    stub = make_stub(h)
    mods = modules(h, pid)
    print('modules:', len(mods))
    total = 0
    tg = {'user32.dll': {'MessageBoxW', 'MessageBoxA', 'MessageBoxExW', 'MessageBoxExA'},
          'user32': {'MessageBoxW', 'MessageBoxA', 'MessageBoxExW', 'MessageBoxExA'}}
    for name, base, size in mods:
        if 'game' in name.lower() or 'standard' in name.lower() or 'esld' in name.lower() or 'skill' in name.lower() or 'system' in name.lower():
            total += patch_iat(h, base, name, stub, tg)
    for name, base, size in mods:
        if name.lower() == 'esld64.dll' and (len(sys.argv) > 2 and sys.argv[2] == 'asserts'):
            for fn in ('?AssertMessageBox@CAssert@esl@@SA_NPEB_W00K@Z', '?AssertMessageBoxOK@CAssert@esl@@SA_NPEB_W0@Z'):
                patch_export(h, base, name, fn)
    print('total MessageBox IAT patched:', total)
    k32.CloseHandle(h)

main()
