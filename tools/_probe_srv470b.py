import sys,struct,os,hashlib,zlib,shutil
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
path=r"D:\g22\_newshop\server\_master\updates\package\470_SQ.pack"
pk=pp.read_pack(path)
count,list_len,blank,data_len=struct.unpack_from("<iiii",pk['hdr'],512)
print("count",count,"list_len",list_len,"blank",blank,"data_len",data_len,"size",os.path.getsize(path))
tgt=None; pos=0
for e in pk['entries']:
    if pp.entry_name(e).lower()=="local\\xml\\skillleveldescription.china.txt":
        tgt=e; tgtpos=pos; break
    pos+=len(e['raw_list'])
print("tgt nt",tgt['nt'],"name",repr(tgt['name']),"liststart",tgtpos,"off",tgt['off'],"csize",tgt['csize'],"usize",tgt['usize'],"seed",tgt['seed'])
raw=pk['data'][tgt['off']:tgt['off']+tgt['csize']]
plain=zlib.decompress(pp.mt_crypt(raw,tgt['seed']))
txt=plain.decode('utf-16-le')
import re
print("srv line:",re.search(r"24264\tadd\([^\n]*",txt).group(0))
print("add34",txt.count("add(34,"),"add25",txt.count("add(25,"))
