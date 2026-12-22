# -*- coding: utf-8 -*-
import zlib
try:
    import zopfli.zlib as zzlib
    HAS = True
except Exception as e:
    HAS = False
    print('zopfli 不可用', e)

data = open(r'D:\g22\_tools\SkillLevelDescription_boost.china.txt', 'rb').read()
print('内容', len(data))
c9 = zlib.compress(data, 9)
print('zlib -9:', len(c9))
if HAS:
    cz = zzlib.compress(data)
    print('zopfli:', len(cz), '塞得进 321800:', len(cz) <= 321800)
    # 校验解压一致
    print('解压一致:', zlib.decompress(cz) == data)
