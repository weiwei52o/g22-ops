import sys,struct,zlib,os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
pk=pp.read_pack(pack)
for nm in ["local\\xml\\skillleveldescription.china.txt","db\\skill\\skillleveldescription.xml"]:
    tgt=None
    for e in pk['entries']:
        if pp.entry_name(e).lower()==nm: tgt=e;break
    raw=pk['data'][tgt['off']:tgt['off']+tgt['csize']]
    print(nm, "csize",tgt['csize'],"flag",tgt['flag'],"seed",tgt['seed'])
    print("  head:",raw[:16].hex())
    for label,data in (("raw",raw),("mt",pp.mt_crypt(raw,tgt['seed']))):
        for wb in (15,-15,31):
            try:
                d=zlib.decompressobj(wb)
                out=d.decompress(data)+d.flush()
                print("   %s wbits=%d -> len %d head %r"%(label,wb,len(out),out[:20]))
            except Exception as ex:
                print("   %s wbits=%d fail %s"%(label,wb,ex))
