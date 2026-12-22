bd=r'D:\g22\_tools\补丁看板.txt'
lines=open(bd,'r',encoding='utf-8-sig').read().splitlines()
out=[]
for l in lines:
    if l.startswith('package/470_SQ.pack|'):
        out.append('package/470_SQ.pack|0a322e8da3f64dc724f70180a99c1cb15029c5117363f50ddaed11e96372c7cf|包内宠物新建表 530 条（删 33000-33101 空壳 + 31 条道具/期限/伙伴，补 18 处图标）；色板 4 列 26px、试穿 y=232，1.3.0')
    else:
        out.append(l)
open(bd,'w',encoding='utf-8',newline='\n').write('\n'.join(out)+'\n')
print('ok', len(out))
