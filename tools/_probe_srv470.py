import sys,struct,os,hashlib
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
path=r"D:\g22\_newshop\server\_master\updates\package\470_SQ.pack"
print("exists",os.path.exists(path),"size",os.path.getsize(path))
print("sha before",hashlib.sha256(open(path,'rb').read()).hexdigest())
pk=pp.read_pack(path)
tgt=None; pos=0
for e in pk['entries']:
    if pp.entry_name(e).lower()=="local\\xml\\skillleveldescription.china.txt":
        tgt=e; tgtpos=pos; break
    pos+=len(e['raw_list'])
print("entries",len(pk['entries']),"list_len",pk['list_len'],"data_len",pk['data_len'])
print("tgt nt",tgt['nt'],"name",repr(tgt['name']),"list start",tgtpos,"off",tgt['off'],"csize",tgt['csize'])
