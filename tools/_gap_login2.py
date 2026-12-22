import re
p = r'D:\g22\_newshop\server\LoginServer64\Log\Common\Log20261214.noti'
t = open(p, 'rb').read().decode('utf-16', 'ignore')
times = re.findall(r'\[(\d\d):(\d\d):(\d\d)\]', t)
print('时间点总数', len(times))
prev = None
for h, m, s in times:
    cur = int(h) * 3600 + int(m) * 60 + int(s)
    if prev is not None and abs(cur - prev) > 120:
        print('空档 %02d:%02d:%02d -> %02d:%02d:%02d  (%d 秒 = %.1f 分)' % (
            prev // 3600, prev % 3600 // 60, prev % 60,
            cur // 3600, cur % 3600 // 60, cur % 60, cur - prev, (cur - prev) / 60))
    prev = cur
print('首尾', times[0] if times else None, times[-1] if times else None)