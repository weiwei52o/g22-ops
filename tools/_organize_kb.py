# -*- coding: utf-8 -*-
import io, re, os, datetime

P = r'D:\g20s2\docs\G20魔改知识档案.md'
text = io.open(P, 'r', encoding='utf-8', newline='').read()

# ---------- 1) 追加第 198 条缺失的第五、六节 ----------
ADD = u'''

### 五、CTimeEventSender 补充（02:30）

- 已排除静态定位：`GameServer(x64).exe`（1,667,584 B）与 `StandardD64.dll`（21,319,168 B）里，`CTimeEventSender` / `readConfig` / `MabiOnTime` 在 **ASCII 与 UTF-16LE 两种编码下均 0 命中**（只搜到无关的 `festia_daily_quest`）。该模块字符串疑似加密或在其他 dll 内。
- 结论：**要修只能靠运行时抓文件访问**——开服 → Process Monitor 过滤 GameServer 进程 → 登录一次 → 看它反复 open 哪个路径返回失败。不抓就无法确定配置文件名。
- **性质**：纯日志噪音，不影响功能（玩家登录登出、玩法都正常），代价只是 `UserNofify-Log.txt` 每月涨几百 KB。**低优先级**。

### 六、09_停止全部服务端.bat 范围核实（02:29）

bat 内 `taskkill /F /T` 只针对 10 个名字：GameServer(x64).exe / ClientD.exe / LoginServer2.exe / Coordinator.exe / MabinogiCashShop.exe / redis-server.exe / Auction.exe / XMLDB.exe / MabiMessengerServer.exe / Authenticator_Console.exe，**不含 AbioticFactor 相关进程**。2026-12-06 02:29 实停验证：10 个进程全部退出，12 个端口全部释放，无残留。
'''

if u'CTimeEventSender 补充' not in text:
    text = text.rstrip('\n') + ADD
    print('已追加第五节、第六节')
else:
    print('第五、六节已存在，跳过')

# ---------- 2) 生成索引 ----------
lines = text.split('\n')
heads = []  # (lineno_1based, title)
for i, ln in enumerate(lines):
    if ln.startswith('## '):
        t = ln[3:].strip()
        if t.startswith('索引'):
            continue
        heads.append((i + 1, t))

GROUPS = [
    (u'服务端 · 启动 / 端口 / 进程 / 崩溃', [u'启动', u'端口', u'进程', u'Coordinator', u'LoginServer', u'崩溃', u'自检', u'开服', u'绑核']),
    (u'数据库 · 宠物表 / 库快照', [u'数据库', u'PetRace', u'宠物表', u'sqlbak', u'Database.rar', u'库']),
    (u'NPC · DevCat / 银行 / 伙伴', [u'NPC', u'npc', u'DevCat', u'银行', u'伙伴']),
    (u'商城 · 商品 / 宠物卡 / 充值', [u'商城', u'宠物卡', u'直发卡', u'商品', u'充值', u'点券', u'订单', u'会员', u'购买']),
    (u'客户端 · pack / 登录界面 / 建角 / 宠物名', [u'pack', u'登录背景', u'登录界面', u'建角', u'色板', u'宠物名', u'问号', u'白卡', u'gfx', u'界面']),
    (u'启动器 · 授权 / 下载 / 更新通道', [u'启动器', u'授权', u'下载', u'网关', u'门', u'指纹', u'更新']),
    (u'网站 · GM 后台 / 排行榜 / 注册', [u'GM', u'排行榜', u'留言板', u'IIS', u'aspx', u'MVC', u'注册', u'改密', u'wwwroot']),
    (u'智能资讯 · 活动 / 签到 / 广告', [u'智能资讯', u'今日内容', u'活动', u'签到', u'广告', u'雪花', u'兼职']),
    (u'工具 · 流程 / 防回归', [u'工具', u'流程', u'防回归', u'看板', u'登记']),
]

def group_of(title):
    for name, kws in GROUPS:
        for kw in kws:
            if kw in title:
                return name
    return u'其他 / 未归类'

idx = []
idx.append(u'## 索引（自动生成 · ' + datetime.datetime.now().strftime('%Y-%m-%d %H:%M') + u'）')
idx.append(u'')
idx.append(u'> 行号是生成时的快照，文件会继续变长；找具体内容请用编辑器搜索条目号或标题关键词。**历史编号不做重排**，避免"第 N 条"这个口头锚点失效。')
idx.append(u'')

# 按主题
buckets = {}
for ln_no, t in heads:
    buckets.setdefault(group_of(t), []).append((ln_no, t))

order = [g[0] for g in GROUPS] + [u'其他 / 未归类']
total_kw = 0
for gname in order:
    items = buckets.get(gname)
    if not items:
        continue
    idx.append(u'### ' + gname + u'（%d 条）' % len(items))
    idx.append(u'')
    for ln_no, t in items:
        idx.append(u'- L%d · %s' % (ln_no, t))
    idx.append(u'')
    total_kw += len(items)

idx.append(u'### 条目总数')
idx.append(u'')
idx.append(u'共 **%d** 个二级条目，文件约 %d 行。' % (len(heads), len(lines)))
idx.append(u'')
idx.append(u'---')
idx.append(u'')

block = u'\n'.join(idx)

# 插入到第 5 行 `---` 之后
if u'## 索引（自动生成' in text:
    # 已有索引，先删掉旧的再插
    text = re.sub(r'## 索引（自动生成[\s\S]*?\n---\n\n', '', text, count=1)

lines = text.split('\n')
pos = None
for i, ln in enumerate(lines[:10]):
    if ln.strip() == '---':
        pos = i + 1
        break
if pos is None:
    pos = 1

new_lines = lines[:pos] + block.split('\n') + lines[pos:]
out = '\n'.join(new_lines)

io.open(P, 'w', encoding='utf-8', newline='').write(out)
print('索引已插入，条目 %d 个，文件 %d 行 / %d KB' % (len(heads), len(new_lines), os.path.getsize(P)//1024))
