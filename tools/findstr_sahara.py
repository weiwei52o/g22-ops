import os,re,sys
d=r'D:\g22\server_yd\server\GameServer64_ch1'
target=b'CSaharaScheduler2'
for f in os.listdir(d):
    if not f.lower().endswith(('.dll','.exe')): continue
    p=os.path.join(d,f)
    try: data=open(p,'rb').read()
    except: continue
    idx=data.find(target)
    if idx>=0:
        print('FOUND in', f, 'at', hex(idx), 'size', len(data))
        # dump printable strings after the hit
        seg=data[idx-200:idx+800]
        out=[m.group().decode('latin1') for m in re.finditer(rb'[ -~]{5,}', seg)]
        for s in out[:40]: print('   ', s)
        print()
