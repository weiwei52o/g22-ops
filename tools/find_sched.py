import os,re
d=r'D:\g22\server_yd\server\GameServer64_ch1'
keys=[b'Child Thread Started', b'CScheduler3', b'Scheduler3::thdProcess']
for f in os.listdir(d):
    if not f.lower().endswith(('.dll','.exe')): continue
    p=os.path.join(d,f)
    try: data=open(p,'rb').read()
    except: continue
    for k in keys:
        i=data.find(k)
        if i<0: continue
        print('### %s 里找到 %s @0x%X' % (f, k.decode(), i))
        seg=data[max(0,i-0x400):i+0x600]
        strs=[m.group().decode('latin1') for m in re.finditer(rb'[ -~]{6,}', seg)]
        for s in strs[:35]: print('    ', s)
        print()
        break
