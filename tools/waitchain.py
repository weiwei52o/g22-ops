import ctypes, ctypes.wintypes as w, sys

adv=ctypes.WinDLL('advapi32', use_last_error=True)
kc=ctypes.WinDLL('kernel32', use_last_error=True)

class WCT_NODE(ctypes.Structure):
    _fields_=[('ObjectType',ctypes.c_int),('ObjectStatus',ctypes.c_int),
              ('_pad',ctypes.c_byte*4),
              ('TypeSpecific',ctypes.c_byte*48)]

OpenThreadWaitChainSession=adv.OpenThreadWaitChainSession
OpenThreadWaitChainSession.restype=ctypes.c_void_p
OpenThreadWaitChainSession.argtypes=[ctypes.c_ulong,ctypes.c_void_p]
GetThreadWaitChain=adv.GetThreadWaitChain
GetThreadWaitChain.restype=ctypes.c_int
GetThreadWaitChain.argtypes=[ctypes.c_void_p,ctypes.c_void_p,ctypes.c_ulong,ctypes.c_ulong,ctypes.POINTER(WCT_NODE),ctypes.POINTER(ctypes.c_ulong)]

SESSION=OpenThreadWaitChainSession(0,None)
print('session handle:',SESSION)
pid=int(sys.argv[1]) if len(sys.argv)>1 else 21928

th32=kc.CreateToolhelp32Snapshot
class THREADENTRY32(ctypes.Structure):
    _fields_=[('dwSize',w.DWORD),('cntUsage',w.DWORD),('th32ThreadID',w.DWORD),('th32OwnerProcessID',w.DWORD),
              ('tpBasePri',ctypes.c_long),('tpDeltaPri',ctypes.c_long),('dwFlags',w.DWORD)]

snap=th32(0x4,pid)
te=THREADENTRY32(); te.dwSize=ctypes.sizeof(te)
ok=kc.Thread32First(snap,ctypes.byref(te))
nodes=(WCT_NODE*32)(); cnt=ctypes.c_ulong(32)
idx=0
while ok:
    if te.th32OwnerProcessID==pid:
        cnt.value=32
        r=GetThreadWaitChain(SESSION,None,0x1|0x2|0x4,te.th32ThreadID,nodes,ctypes.byref(cnt))
        print('--- thread %d  rc=%d nodes=%d' % (te.th32ThreadID, r, cnt.value))
        if r:
            for i in range(cnt.value):
                print('    node%d type=%d status=%d' % (i,nodes[i].ObjectType,nodes[i].ObjectStatus))
                # thread id is at offset 8 in TypeSpecific
                if nodes[i].ObjectType==0:
                    tid=ctypes.c_ulong.from_buffer_copy(bytes(nodes[i].TypeSpecific[0:4])).value
                    print('       thread=%d' % tid)
                if nodes[i].ObjectType==1:
                    h=ctypes.c_ulonglong.from_buffer_copy(bytes(nodes[i].TypeSpecific[0:8])).value
                    print('       handle=0x%x' % h)
    ok=kc.Thread32Next(snap,ctypes.byref(te))
kc.CloseHandle(snap)
