import re, os, shutil, time, hashlib

root = r'D:\g22\server_yd\server'
servers = ['LoginServer64', 'GameServer64_ch1', 'GameServer64_house', 'AuctionServer', 'Coordinator64']
bad = ['490393', '500008', '490394', '490397', '490398', '491005']

# 以 LoginServer64 的当前(原版覆盖后)为起点，但 PetRaceDesc 用我们修好的 917214 版
fixed_racedesc_path = r'D:\g22\server_yd\server\GameServer64_ch1\data\db\Pet\PetRaceDesc.xml'

def read16(p):
    b = open(p, 'rb').read()
    return (b[:2] == b'\xff\xfe'), (b[2:] if b[:2] == b'\xff\xfe' else b)

def write16(p, had_bom, payload):
    with open(p, 'wb') as f:
        if had_bom:
            f.write(b'\xff\xfe')
        f.write(payload)

# 1) 恢复 ch1 的 PetRaceDesc 为 917214（我之前修好的）
src_b = open(fixed_racedesc_path, 'rb').read()
print('ch1 PetRaceDesc 当前:', len(src_b), 'B')

for srv in servers:
    pdir = os.path.join(root, srv, 'data', 'db', 'Pet')
    if not os.path.isdir(pdir):
        print(f'{srv}: Pet 目录不存在，跳过')
        continue
    print(f'\n===== {srv} =====')
    for fn in sorted(os.listdir(pdir)):
        if not fn.lower().endswith('.xml'):
            continue
        p = os.path.join(pdir, fn)
        had_bom, raw = read16(p)
        txt = raw.decode('utf-16-le', 'ignore')
        orig_len = len(txt)
        total_removed = 0
        for bid in bad:
            # 匹配任意标签中包含 ID = "bid" 的自闭合元素或多行元素
            pat = re.compile(r'[ \t]*<\w+[^>]*?\bID\s*=\s*"%s"[^>]*?/>\s*\r?\n?' % bid, re.S)
            txt, n1 = pat.subn('', txt)
            if n1 == 0:
                pat2 = re.compile(r'[ \t]*<(\w+)[^>]*?\bID\s*=\s*"%s"[^>]*?>.*?</\1>\s*\r?\n?' % bid, re.S)
                txt, n1 = pat2.subn('', txt)
            total_removed += n1
        if total_removed:
            shutil.copy2(p, p + '.bak_drop6_' + time.strftime('%H%M%S'))
            write16(p, had_bom, txt.encode('utf-16-le'))
            print(f'  {fn}: 删除 {total_removed} 处，大小 {orig_len*2+2} -> {os.path.getsize(p)}')
        else:
            print(f'  {fn}: 无需改动')

    # 2) 统一 PetRaceDesc 为 917214 版
    tgt = os.path.join(pdir, 'PetRaceDesc.xml')
    if os.path.exists(tgt):
        shutil.copy2(tgt, tgt + '.bak_pre917_' + time.strftime('%H%M%S'))
        with open(tgt, 'wb') as f:
            f.write(src_b)
        print(f'  PetRaceDesc.xml 强制设为 {os.path.getsize(tgt)} B md5={hashlib.md5(src_b).hexdigest()[:8]}')

print('\n完成')
