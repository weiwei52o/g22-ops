# -*- coding: utf-8 -*-
import zlib, itertools
data = open(r'D:\G22_DIAG\_pack1_itemdb_new.txt', 'rb').read()
cap = 1877075
best = None
for lvl in range(1, 10):
    for strat in (zlib.Z_DEFAULT_STRATEGY, zlib.Z_FILTERED, zlib.Z_RLE, zlib.Z_HUFFMAN_ONLY):
        for mem in (8, 9, 7):
            try:
                c = zlib.compressobj(lvl, zlib.DEFLATED, 15, mem, strat)
                blob = c.compress(data) + c.flush()
            except Exception:
                continue
            if best is None or len(blob) < best[0]:
                best = (len(blob), lvl, strat, mem)
print('best', best, 'cap', cap, 'ok', best[0] <= cap)