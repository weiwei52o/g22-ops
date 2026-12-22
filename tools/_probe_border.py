from PIL import Image
def probe(path):
    im = Image.open(path).convert('RGB'); px = im.load()
    print(path.split('\\')[-1][:12])
    for y in range(370, 620, 10):
        # 在面板右侧边界附近取几个点
        row = [px[x,y] for x in (428, 432, 436, 440)]
        print('  y=%d' % y, row)
for p in (r'C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\65277d19-e064-4cd1-905f-74ea4d272c27.png',
          r'C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\ee24dbb4-c9e1-422d-98e1-b07bf8a2b969.png'):
    probe(p)
