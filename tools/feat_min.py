# -*- coding: utf-8 -*-
"""生成最小化 features.xml.compiled（仅一个 Setting，0 个 Feature），用于验证服务端是否能干净加载。"""
import sys

def lp(s):
    b = s.encode('utf-8')
    enc = bytes(((x ^ 0x80) & 0xFF) for x in b)
    return len(b).to_bytes(2, 'little') + enc

def build(name='Regular, China', locale='China', gen=25, season=4):
    out = bytearray()
    out += (1).to_bytes(2, 'little')          # settingCount
    out += lp(name) + lp(locale)
    out += bytes([gen, season, 0])            # generation, season, flags
    out += (0).to_bytes(2, 'little')          # featureCount
    return bytes(out)

if __name__ == '__main__':
    path = sys.argv[1]
    data = build(*(sys.argv[2:3] or []))
    open(path, 'wb').write(data)
    print('written', path, len(data), 'bytes')
