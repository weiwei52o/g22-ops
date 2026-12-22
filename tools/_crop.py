from PIL import Image
im = Image.open(r'C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\65277d19-e064-4cd1-905f-74ea4d272c27.png')
print(im.size)
crop = im.crop((240, 150, 470, 780)).resize((460, 1260), Image.LANCZOS)
crop.save(r'D:\g22\_tools\_crop_now.png')
print('ok')
