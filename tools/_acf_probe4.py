import os, io
d = r'D:\g22\_tools\_acf_dump'
for fn in sorted(os.listdir(d)):
    p = os.path.join(d, fn)
    raw = open(p,'rb').read()
    enc = 'utf-16' if raw[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8'
    t = raw.decode(enc, 'ignore')
    keys = ['PreviewButton','试穿','1440','SelectColorFrame','CheckBox']
    print('%-70s %-7s %s' % (fn, enc, ' '.join('%s=%d'%(k,t.count(k)) for k in keys)))
