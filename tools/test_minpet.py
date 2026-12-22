# -*- coding: utf-8 -*-
"""测试：宠物种族表最小化后，登录服是否仍报 Pet Race Desc Failed"""
import os, subprocess, time, glob, ctypes, sys
from ctypes import wintypes

LS = r'D:\g22\_extract_g22srv_full\server\LoginServer64'
PET = os.path.join(LS, 'data', 'db', 'Pet', 'PetRaceDesc.xml')
PETBAK = os.path.join(LS, 'data', 'db', 'Pet', 'PetRaceDesc.xml.fullbak')
MIN = '''<?xml version="1.0" encoding="UTF-16" ?>
<PetRaceDesc>
\t<Pet ID = "200001" position_index = "10" AI_Normal = "aidescdata_dog" AI_Idle = "aidescdata_pet_idle" Exp_Factor = "1.5" LimitTime = "116" Init_Age = "1" Init_Life = "48" Init_Mana = "37" Init_Stamina = "40" Init_STR = "21" Init_INT = "16" Init_DEX = "22" Init_WILL = "26" Init_LUCK = "24" Init_Defence = "0" Init_Protect = "2" Color1 = "b08048" Color2 = "808080" Color3 = "a0a0a0" ColorRange1 = "080808" ColorRange2 = "080808" ColorRange3 = "080808" Card_Mesh = "pet_card_01" Card_Texture = "pet_card_qmark_dog" Card_Icon = "data/gfx/image/GUI_miniportrait_card_pet_dog.dds" Init_Desc = "dog" Skill_Icon_Img = "data/gfx/gui/GUI_pet_summon_001.dds" Skill_Icon_Idx = "0" Type_life = "1" Type_size = "2" Type_fly = "1" Type_shape = "1" IsPetQuestEnable = "True" IsPetHouseEnable = "True" />
</PetRaceDesc>
'''

if not os.path.exists(PETBAK):
    os.rename(PET, PETBAK)
with open(PET, 'wb') as f:
    f.write(b'\xff\xfe' + MIN.replace('\n', '\r\n').encode('utf-16-le'))
print('已写最小宠物表', os.path.getsize(PET))

subprocess.run(r'taskkill /IM LoginServer2.exe /F', shell=True, capture_output=True)
time.sleep(1)
for pat in ('errorlog.txt', 'exceptionlog.txt', 'gameserver.crash_handler.log', '*.mdmp', '*.callstack.log'):
    for fp in glob.glob(os.path.join(LS, pat)):
        try:
            os.remove(fp)
        except Exception as e:
            print('删除失败', fp, e)

p = subprocess.Popen([os.path.join(LS, 'LoginServer2.exe'), 'setting:file://data/features.xml=Regular, China'], cwd=LS)
print('PID', p.pid)

u = ctypes.windll.user32
t0 = time.time()
while time.time() - t0 < 100:
    hits = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(h, l):
        pp = wintypes.DWORD()
        u.GetWindowThreadProcessId(h, ctypes.byref(pp))
        if pp.value == p.pid:
            cls = ctypes.create_unicode_buffer(128)
            u.GetClassNameW(h, cls, 128)
            if cls.value == '#32770':
                hits.append(h)
        return True

    u.EnumWindows(cb, 0)
    for h in hits:
        btns = []

        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def fbtn(ch, l):
            c = ctypes.create_unicode_buffer(128)
            u.GetClassNameW(ch, c, 128)
            if c.value == 'Button':
                btns.append(ch)
            return True

        u.EnumChildWindows(h, fbtn, 0)
        for b in btns:
            u.SendMessageW(b, 0x00F5, 0, 0)
        print('关闭弹窗', hex(h))
    if p.poll() is not None:
        print('进程退出 code', p.returncode)
        break
    time.sleep(2)

print('存活:', p.poll() is None)
log = os.path.join(LS, 'gameserver.crash_handler.log')
if os.path.exists(log):
    print('---- 崩溃日志 ----')
    print(open(log, encoding='utf-8', errors='replace').read()[-1500:])
