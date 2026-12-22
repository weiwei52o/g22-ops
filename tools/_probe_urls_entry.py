import sys, zlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
pk = pp.read_pack(pack)
data = open(pack,'rb').read()
ds = pk['data_start']
print('data_start', ds, '数据区声明', 426012688, '文件', len(data))
# 找最后结束的几条
byt = sorted(pk['entries'], key=lambda e: e['off'])
print('--- 末尾 5 条（按偏移）')
for e in byt[-5:]:
    print('  ', pp.entry_name(e), 'off', e['off'], 'csize', e['csize'], 'end', e['off']+e['csize'])
print('--- urls 相关条目')
for e in pk['entries']:
    nm = pp.entry_name(e).lower()
    if 'urls' in nm:
        print('  ', pp.entry_name(e), 'off', e['off'], 'csize', e['csize'], 'usize', e['usize'], 'flag', e['flag'], 'seed', e['seed'])
        if e['off']+e['csize'] <= len(data)-ds:
            raw = zlib.decompress(pp.mt_crypt(data[ds+e['off']:ds+e['off']+e['csize']], e['seed']))
            txt = raw.decode('utf-16-le', 'replace')
            for kw in ('343499','127.0.0.1','18085','ServerIP','Login'):
                idx = txt.find(kw)
                print('    含', kw, ':', idx>=0)
        else:
            print('    超出文件末尾！')
