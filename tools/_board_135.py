import hashlib
board = r'D:\g22\_tools\补丁看板.txt'
raw = open(board, 'rb').read().decode('utf-8')
lines = raw.split('\n')
new_pack = 'package/470_SQ.pack|b62bc394f91f60dddbb5db2afb141d17ad5bd5caab065a6cbaa45b1ab2c9e161|1.3.5：包内名字表 race.china.txt 补进 561 条宠物ID键（110801-730210），宠物名不再显示问号'
name_sha, name_size = None, None
h = hashlib.sha256(open(r'D:\MabinogiPotato\data\local\xml\Race.china.txt', 'rb').read()).hexdigest()
name_line = 'data/local/xml/Race.china.txt|%s|1.3.5：名字表加 561 条宠物ID键（UTF-16，10828 键）' % h
out = []
done_pack = False
for ln in lines:
    if ln.startswith('package/470_SQ.pack|'):
        out.append(new_pack); done_pack = True
    elif ln.startswith('data/local/xml/Race.china.txt|'):
        out.append(name_line)
    elif ln.strip() and ln.strip() == 'data/gfx/image/gui_miniportrait_card_pet_unknown.dds|d2fe35035f2d1bb9f6c5f204d269f4f8712953b6b4d4fd6ccee6aa122be07092|空壳宠占位图标（灰底问号，32x32 DXT1）':
        out.append(ln)
        out.append(name_line)
    else:
        out.append(ln)
raw2 = '\n'.join(out)
open(board, 'wb').write(raw2.encode('utf-8'))
print('看板已更新；当前行数', len([x for x in raw2.split('\n') if x.strip() and not x.startswith('#')]))
print('名字表 sha', h)
