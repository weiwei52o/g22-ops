import re, sys
sys.path.insert(0, r'D:\g22\_tools')
# 用现有 dump 脚本读包内条目
import subprocess, os
def dump(entry, out):
    r = subprocess.run(['py', r'D:\g22\_tools\_dump_entry.py', entry], capture_output=True)
    return r.stdout

for entry in [r'db\pet\petagetable.xml', r'db\pet\petskilltable.xml', r'db\pet\petgenerationtable.xml']:
    p = subprocess.run(['py', r'D:\g22\_tools\_dump_entry.py', entry], capture_output=True)
    raw = p.stdout
    print(entry, 'stdout len', len(raw), 'head', raw[:40])
