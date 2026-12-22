from PIL import Image
a = Image.open(r'C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\65277d19-e064-4cd1-905f-74ea4d272c27.png').convert('RGB')
b = Image.open(r'C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\ee24dbb4-c9e1-422d-98e1-b07bf8a2b969.png').convert('RGB')
print(a.size, b.size)
box = (270, 160, 450, 620)
ca = a.crop(box); cb = b.crop(box)
w,h = ca.size
canvas = Image.new('RGB', (w*2+10, h), (255,0,0))
canvas.paste(ca,(0,0)); canvas.paste(cb,(w+10,0))
canvas = canvas.resize((int((w*2+10)*1.8), int(h*1.8)), Image.LANCZOS)
canvas.save(r'D:\g22\_tools\_cmp_189_190.png')
print('ok')
