import sys, zlib, hashlib
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

orig = open(r'D:\G22_PROJECT_MEMORY\_backups\20261203_194932\orig_entry_payload.bin','rb').read()
print('原payload', len(orig))
for seed in (240822,):
    try:
        blob = pp.mt_crypt(orig, seed)
        raw = zlib.decompress(blob)
        print('seed', seed, 'decompress ok', len(raw), hashlib.sha256(raw).hexdigest())
    except Exception as ex:
        print('seed', seed, 'FAIL', ex)

data = open(r'D:\MabinogiPotato\package\470_SQ.pack','rb').read()
cur = data[46350862:46350862+2490]
print('当前切片长度', len(cur))
for seed in (1234567,):
    try:
        blob = pp.mt_crypt(cur, seed)
        print('解密前16字节', blob[:16].hex())
        raw = zlib.decompress(blob)
        print('ok', len(raw), hashlib.sha256(raw).hexdigest())
    except Exception as ex:
        print('seed', seed, 'FAIL', type(ex).__name__, ex)
        print('解密后前16字节', blob[:16].hex())
