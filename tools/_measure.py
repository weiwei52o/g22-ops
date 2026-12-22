from PIL import Image
def bands(path):
    im = Image.open(path).convert('RGB')
    px = im.load()
    rows=[]
    for y in range(170, 640):
        cnt=0
        for x in range(295, 425):
            r,g,b = px[x,y]
            # 背景是蓝色调：b 明显大于 r，且饱和度高
            if not (b > r and b > g and r < 120):
                cnt+=1
        rows.append((y,cnt))
    # 找出非背景的行区间
    seg=[]; start=None
    for y,c in rows:
        if c>20:
            if start is None: start=y
            end=y
        else:
            if start is not None:
                seg.append((start,end)); start=None
    if start: seg.append((start,end))
    return seg
for p in (r'C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\65277d19-e064-4cd1-905f-74ea4d272c27.png',
          r'C:\Users\youyou\AppData\Local\Doubao\User Data\ClipboardTemp\ee24dbb4-c9e1-422d-98e1-b07bf8a2b969.png'):
    print(p.split('\\')[-1][:10], bands(p))
