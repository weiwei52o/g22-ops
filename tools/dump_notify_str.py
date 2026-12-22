import re
p = r'D:\g22\_newshop\server\GameServer64_ch1\ChinaPTC\server\UserNotify(x64).dll'
b = open(p,'rb').read()
# 提取严格 ASCII 标识符（字母开头，只含字母数字下划线点，长度>=3）
cands = [m.group(0) for m in re.finditer(rb'[A-Za-z][A-Za-z0-9_.]{2,40}', b)]
seen = []
for c in cands:
    s = c.decode('ascii')
    if s not in seen:
        seen.append(s)
print('候选标识符 %d 个' % len(seen))
# 打印看起来像 INI 键/配置项的
keys = [s for s in seen if re.fullmatch(r'[a-z][a-z0-9_]{2,30}', s)]
print('--- 全小写标识符（可能是 ini key）---')
print('\n'.join(keys))
