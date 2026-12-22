import re
p = r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt'
raw = open(p, 'rb').read()
print('size', len(raw), 'BOM', raw[:3] == b'\xef\xbb\xbf')
print('CRLF', raw.count(b'\r\n'), '裸LF', raw.count(b'\n') - raw.count(b'\r\n'))
t = raw.decode('utf-8-sig')
bare = [i for i, line in enumerate(t.split('\n')) if not line.endswith('\r')]
# 找出裸 LF 的行号（0基）
lines = t.split('\n')
bad = [(i, lines[i][:60]) for i in range(len(lines) - 1) if not lines[i].endswith('\r')]
print('裸LF行数', len(bad))
for b in bad[:20]:
    print('  ', b)