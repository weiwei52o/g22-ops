import io
p = r'D:\G22_PROJECT_MEMORY\03_修改变更记录.md'
t = io.open(p, encoding='utf-8-sig').read()
lines = t.split('\n')
for i in range(3700, 3800):
    print('%4d: %s' % (i+1, lines[i][:230]))
