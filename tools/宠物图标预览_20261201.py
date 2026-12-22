# -*- coding: utf-8 -*-
"""把 DDS 宠物图标拼成预览大图（PNG），用于肉眼判断哪些是坏图/白底块。"""
import os, re, struct, zlib, sys


def read_dds(path):
    b = open(path, 'rb').read()
    w = struct.unpack_from('<I', b, 16)[0]
    pitch = struct.unpack_from('<I', b, 20)[0]
    px = b[128:]
    out = []
    if pitch == 8192:
        vals = struct.unpack_from('<%dH' % (w * w), px, 0)
        for v in vals:
            a = 255 if v & 0x8000 else 0
            out.append((((v >> 10) & 31) * 255 // 31, ((v >> 5) & 31) * 255 // 31, (v & 31) * 255 // 31, a))
    elif pitch == 16384:
        vals = struct.unpack_from('<%dH' % (w * w * 2), px, 0)
        for i in range(w * w):
            c, a = vals[i * 2], vals[i * 2 + 1]
            out.append((((c >> 10) & 31) * 255 // 31, ((c >> 5) & 31) * 255 // 31, (c & 31) * 255 // 31,
                        255 if a & 0x8000 else 0))
    else:
        return None, 0
    return out, w


def png(path, W, H, pix):
    raw = b''.join(b'\x00' + bytes(pix[y * W * 4:(y + 1) * W * 4]) for y in range(H))

    def chunk(t, d):
        c = t + d
        return struct.pack('>I', len(d)) + c + struct.pack('>I', zlib.crc32(c) & 0xffffffff)
    hdr = struct.pack('>IIBBBBB', W, H, 8, 6, 0, 0, 0)
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', hdr)
                           + chunk(b'IDAT', zlib.compress(raw, 6)) + chunk(b'IEND', b''))


def sheet(files, out, cols=8, tile=64, bg=(30, 30, 34)):
    rows = (len(files) + cols) // cols
    W, H = cols * tile, rows * tile
    pix = bytearray()
    for y in range(H):
        for x in range(W):
            pix += bytes(bg) + b'\xff'
    for i, (name, px, w) in enumerate(files):
        cx, cy = (i % cols) * tile, (i // cols) * tile
        for y in range(min(w, tile)):
            for x in range(min(w, tile)):
                r, g, b, a = px[y * w + x]
                if a:
                    o = ((cy + y) * W + cx + x) * 4
                    pix[o:o + 4] = bytes((r, g, b, 255))
    png(out, W, H, pix)


if __name__ == '__main__':
    LOC = r'D:\MabinogiPotato\data\gfx\gui\pet'
    ORIG = r'D:\g22\_tools\_pet_icons_orig_20261201'
    orig = {f for f in os.listdir(ORIG) if f.endswith('.dds')}
    allf = sorted(f for f in os.listdir(LOC) if f.endswith('.dds'))
    self_made = [f for f in allf if f not in orig]
    os.makedirs(r'D:\g22\_tools\_pet_preview_20261201', exist_ok=True)
    out = r'D:\g22\_tools\_pet_preview_20261201'
    for tag, group in (('selfmade', self_made), ('orig', sorted(orig))):
        for part in range(0, min(len(group), 192), 64):
            files = []
            for f in group[part:part + 64]:
                px, w = read_dds(os.path.join(LOC, f))
                if px:
                    files.append((f, px, w))
            sheet(files, os.path.join(out, '%s_%03d.png' % (tag, part)), 8, 64)
            print('写出', os.path.join(out, '%s_%03d.png' % (tag, part)), '共', len(files), '张')
