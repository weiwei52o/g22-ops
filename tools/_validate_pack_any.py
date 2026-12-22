import sys, zlib, time
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

pack = sys.argv[1] if len(sys.argv) > 1 else r'D:\MabinogiPotato\package\470_SQ.pack'
t0=time.time()
pk = pp.read_pack(pack)
data = open(pack,'rb').read()
ds = pk['data_start']
bad=[]
ok=0
for e in pk['entries']:
    try:
        blob = data[ds+e['off']: ds+e['off']+e['csize']]
        raw = zlib.decompress(pp.mt_crypt(blob, e['seed']))
        if len(raw) != e['usize']:
            bad.append((pp.entry_name(e), 'usize', len(raw), e['usize']))
        else:
            ok+=1
    except Exception as ex:
        bad.append((pp.entry_name(e), repr(ex)))
print('条目', len(pk['entries']), '正常', ok, '异常', len(bad), '耗时 %.1fs'%(time.time()-t0))
for b in bad[:6]:
    print('  BAD', b)
print('文件', len(data), ' 544+list+data =', 544+pk['list_len']+sum(e['csize'] for e in pk['entries']))
