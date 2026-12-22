import io, os, shutil, re, sys

DO = '--commit' in sys.argv
targets = [
    r'D:\g22\_newshop\server\GameServer64_ch1\data\db\RandomItemSet.xml',
    r'D:\g22\_newshop\server\GameServer64_house\data\db\RandomItemSet.xml',
    r'D:\g22\_newshop\server\LoginServer64\data\db\RandomItemSet.xml',
]
KILL = ['id:28979', 'id:28981']

for p in targets:
    raw = open(p, 'rb').read()
    assert raw[:2] == b'\xff\xfe', p + ' 不是 UTF-16LE BOM'
    txt = raw.decode('utf-16')
    nl = '\r\n' if '\r\n' in txt else '\n'
    lines = txt.split(nl)
    # 定位 3001 组范围
    start = next(i for i, l in enumerate(lines) if '<Set id="3001"' in l)
    end = next(i for i in range(start + 1, len(lines)) if '</Set>' in lines[i])
    keep, removed = [], []
    for i, l in enumerate(lines):
        if start < i < end and any(k in l for k in KILL):
            removed.append(l.strip()); continue
        keep.append(l)
    print(p)
    print('  命中行:', removed)
    if DO and removed:
        shutil.copy2(p, p + '.bak_20261215_dropfix')
        out = nl.join(keep).encode('utf-16')
        assert len(out) < len(raw)
        open(p, 'wb').write(out)
        # 复核
        t2 = open(p, 'rb').read().decode('utf-16')
        import xml.etree.ElementTree as ET
        ET.fromstring(t2.lstrip('\ufeff'))
        print('  已写入，新大小', os.path.getsize(p), 'XML 解析 OK')
print('DRY-RUN' if not DO else 'COMMITTED')