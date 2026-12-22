import sys, zlib, struct, time
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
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
            bad.append((pp.entry_name(e), 'usize不符', len(raw), e['usize']))
        else:
            ok+=1
    except Exception as ex:
        bad.append((pp.entry_name(e), str(ex), e['off'], e['csize'], e['usize'], e['seed'], e['flag']))
print('条目总数', len(pk['entries']), '正常', ok, '异常', len(bad), '耗时 %.1fs'%(time.time()-t0))
for b in bad[:10]:
    print('  BAD', b)

# 检查区间是否重叠 / 越界
entries = pk['entries']
by_off = sorted(entries, key=lambda e: e['off'])
overlap=0
prev_end=-1
prev_name=''
for e in by_off:
    if e['off'] < prev_end:
        overlap+=1
        if overlap<=5:
            print('  重叠:', prev_name, '<->', pp.entry_name(e), prev_end, e['off'])
    if e['off']+e['csize'] > prev_end:
        prev_end = e['off']+e['csize']; prev_name = pp.entry_name(e)
print('重叠条目数', overlap, ' 数据区末尾', prev_end, ' 声明数据区长度', pk['data_len'] if 'data_len' in pk else 'n/a')
print('文件长度', len(data))
