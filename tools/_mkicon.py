from PIL import Image
src=r"C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\4edb65c0-a924-406b-9642-5b55b695e3ff.png"
im=Image.open(src).convert("RGBA")
print("原图", im.size)
W,H=im.size
# 去底部水印：截到 92% 高度
im=im.crop((0,0,W,int(H*0.93)))
W,H=im.size
# 方形居中裁剪（略偏左，含两人）
side=H
cx=int(W*0.5)
left=max(0,cx-side//2); top=0
im2=im.crop((left,top,left+side,top+side))
im2.save(r"D:\MabinogiPotato\system\icon_luoqi_preview.png")
sizes=[(256,256),(128,128),(64,64),(48,48),(32,32),(24,24),(16,16)]
im2.resize((256,256),Image.LANCZOS).save(r"D:\MabinogiPotato\system\icon_luoqi.ico",format="ICO",sizes=sizes)
print("已生成", im2.size)
