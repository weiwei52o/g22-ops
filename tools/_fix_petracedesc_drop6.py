import re, os, shutil, hashlib

src = r'D:\g22\server_yd\server\_master\updates\data\db\pet\PetRaceDesc.xml'
targets = [
    r'D:\g22\server_yd\server\LoginServer64\data\db\Pet\PetRaceDesc.xml',
    r'D:\g22\server_yd\server\GameServer64_ch1\data\db\Pet\PetRaceDesc.xml',
    r'D:\g22\server_yd\server\GameServer64_house\data\db\Pet\PetRaceDesc.xml',
    r'D:\g22\server_yd\server\AuctionServer\data\db\Pet\PetRaceDesc.xml',
    r'D:\g22\server_yd\server\Coordinator64\data\db\Pet\PetRaceDesc.xml',
]
bad = ['490393', '500008', '490394', '490397', '490398', '491005']

raw = open(src, 'rb').read()
assert raw[:2] == b'\xff\xfe', raw[:4]
t = raw[2:].decode('utf-16-le')

removed = 0
for bid in bad:
    # 自闭合 <Pet ... />  或多行
    pat = re.compile(r'[ \t]*<Pet\s+ID\s*=\s*"%s"[^>]*?/>\s*\r?\n?' % bid, re.S)
    t2, n = pat.subn('', t)
    if n == 0:
        print(f'!! {bid} 未匹配到自闭合形式，尝试整块')
        pat2 = re.compile(r'[ \t]*<Pet\s+ID\s*=\s*"%s".*?</Pet>\s*\r?\n?' % bid, re.S)
        t2, n = pat2.subn('', t)
    print(f'{bid}: 删除 {n} 处')
    removed += n
    t = t2

# 校验
left = re.findall(r'<Pet\s+ID\s*=\s*"(\d+)"', t)
print('剩余 <Pet> 条目:', len(left))
still_bad = [x for x in bad if x in left]
print('仍存在的坏 ID:', still_bad)

out = b'\xff\xfe' + t.encode('utf-16-le')
print(f'新大小: {len(raw)} -> {len(out)} B')

for dst in targets:
    if not os.path.exists(dst):
        print(f'跳过(不存在): {dst}')
        continue
    shutil.copy2(dst, dst + '.bak_drop6_' + __import__('time').strftime('%H%M%S'))
    with open(dst, 'wb') as f:
        f.write(out)
    h = hashlib.md5(out).hexdigest()[:8]
    print(f'已写: {dst}  ({os.path.getsize(dst)} B, md5={h})')
