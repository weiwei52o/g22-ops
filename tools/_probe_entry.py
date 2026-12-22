import sys,struct,os
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
pack=r"D:\MabinogiPotato\package\470_SQ.pack"
pk=pp.read_pack(pack)
for e in pk['entries']:
    if pp.entry_name(e).lower()=="local\\xml\\skillleveldescription.china.txt":
        print("nt=",e['nt'])
        print("name raw:",repr(e['name']))
        print("name len:",len(e['name']))
        print("raw_list len:",len(e['raw_list']))
        print("raw_list head:",e['raw_list'][:80].hex())
        print("off",e['off'],"csize",e['csize'],"usize",e['usize'],"flag",e['flag'],"seed",e['seed'])
        # 计算该条目在 list 中的起始位置
        pos=0
        for i,x in enumerate(pk['entries']):
            if x is e:
                print("list index",i,"start",pos,"end",pos+len(x['raw_list']))
                break
            pos+=len(x['raw_list'])
        break
