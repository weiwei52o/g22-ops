import os, re
root = r'D:\MabinogiPotato'
keys = [b'PreviewButton', b'gfTutorialRenewal2014', b'PreviewFrame']
for fn in os.listdir(root):
    if not fn.lower().endswith(('.exe','.dll')): continue
    p = os.path.join(root, fn)
    try:
        sz = os.path.getsize(p)
        if sz > 200*1024*1024: 
            print('skip big', fn, sz); continue
        data = open(p,'rb').read()
    except Exception as e:
        print('err', fn, e); continue
    hits = {k.decode(): data.count(k) for k in keys}
    u16 = {k.decode()+'(utf16)': data.count(k.decode().encode('utf-16-le')) for k in keys}
    if any(hits.values()) or any(u16.values()):
        print(fn, sz, hits, u16)
    else:
        print(fn, sz, 'none')
