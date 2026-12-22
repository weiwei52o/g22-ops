import re
raw=open(r'D:\g22\_tools\_pk_petracedesc.xml','rb').read().decode('utf-16')
blocks=re.findall(r'<Pet ID = "(\d+)" position_index = "(\d+)"([^>]*)>', raw)
print('总条目', len(blocks))
from collections import Counter
shells=[b for b in blocks if 33000<=int(b[0])<=33101]
print('空壳 position_index 分布', Counter(b[1] for b in shells).most_common(6))
others=[b for b in blocks if not (33000<=int(b[0])<=33101)]
print('其它 position_index 分布', Counter(b[1] for b in others).most_common(6))
print('空壳样例', shells[0][0], shells[0][1], shells[0][2][:120])
print('普通样例', others[0][0], others[0][1], others[0][2][:120])
# 检查是否有其它隐藏开关字样
print('含 Init_Desc 为空', sum(1 for b in blocks if 'Card_Icon' not in b[2]))
