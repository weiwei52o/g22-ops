# -*- coding: utf-8 -*-
import io, re, os, datetime

P = r'D:\g20s2\docs\G20魔改知识档案.md'
text = io.open(P, 'r', encoding='utf-8', newline='').read()

# 1) 删除旧索引
text = re.sub(r'## 索引（自动生成[\s\S]*?\n---\n\n', '', text, count=1)

lines = text.split('\n')
pos = None
for i, ln in enumerate(lines[:10]):
    if ln.strip() == '---':
        pos = i + 1
        break
if pos is None:
    pos = 1

heads = [(i + 1, ln[3:].strip()) for i, ln in enumerate(lines) if ln.startswith('## ')]

GROUPS = [
    (u'启动器 · 授权 / 下载 / 更新通道', [u'启动器', u'授权', u'下载', u'网关', u'门', u'指纹', u'更新', u'码']),
    (u'服务端 · 启动 / 端口 / 进程 / 崩溃', [u'开服', u'端口', u'进程', u'Coordinator', u'LoginServer', u'崩溃', u'自检', u'绑核', u'GameServer', u'服务端', u'内存', u'dump', u'Dump']),
    (u'数据库 · 宠物表 / 库快照', [u'数据库', u'PetRace', u'宠物表', u'sqlbak', u'Database.rar', u'库快照', u'建库']),
    (u'NPC · DevCat / 银行 / 伙伴', [u'NPC', u'npc', u'DevCat', u'银行', u'伙伴', u'怪物宿主']),
    (u'商城 · 商品 / 宠物卡 / 充值', [u'商城', u'宠物卡', u'直发卡', u'商品', u'充值', u'点券', u'订单', u'会员', u'购买', u'详情页', u'点数条', u'货']),
    (u'客户端 · pack / 登录界面 / 建角 / UI', [u'pack', u'登录背景', u'登录界面', u'建角', u'色板', u'宠物名', u'问号', u'白卡', u'gfx', u'界面', u'UI', u'顶栏', u'布局', u'导航', u'面板', u'按钮']),
    (u'网站 · GM 后台 / 排行榜 / 注册', [u'GM', u'排行榜', u'留言板', u'IIS', u'aspx', u'MVC', u'注册', u'改密', u'wwwroot', u'站点']),
    (u'智能资讯 · 活动 / 签到 / 广告', [u'智能资讯', u'今日内容', u'活动', u'签到', u'广告', u'雪花', u'兼职']),
    (u'工具 · 流程 / 防回归', [u'工具', u'流程', u'防回归', u'看板', u'登记', u'索引']),
]

def group_of(title):
    for name, kws in GROUPS:
        for kw in kws:
            if kw in title:
                return name
        # 注意：不 break，继续尝试下一组
    return u'其他 / 未归类'

buckets = {}
for ln_no, t in heads:
    buckets.setdefault(group_of(t), []).append((ln_no, t))
order = [g[0] for g in GROUPS] + [u'其他 / 未归类']

def build_block(offset):
    out = []
    out.append(u'## 索引（自动生成 · ' + datetime.datetime.now().strftime('%Y-%m-%d %H:%M') + u'）')
    out.append(u'')
    out.append(u'> 行号是按本索引自身长度校正过的真实行号。历史编号不重排，避免"第 N 条"这个口头锚点失效。找内容也可直接搜条目号。')
    out.append(u'')
    for gname in order:
        items = buckets.get(gname)
        if not items:
            continue
        out.append(u'### ' + gname + u'（%d 条）' % len(items))
        out.append(u'')
        for ln_no, t in items:
            real = ln_no + offset if ln_no > pos else ln_no
            out.append(u'- L%d · %s' % (real, t))
        out.append(u'')
    out.append(u'### 条目总数')
    out.append(u'')
    out.append(u'共 **%d** 个二级条目，文件现在约 %d 行。' % (len(heads), len(lines) + offset))
    out.append(u'')
    out.append(u'---')
    out.append(u'')
    return out

b0 = build_block(0)
k = len(b0)
b1 = build_block(k)

new_lines = lines[:pos] + b1 + lines[pos:]
io.open(P, 'w', encoding='utf-8', newline='').write('\n'.join(new_lines))

print(u'索引行数 %d，条目 %d，最终 %d 行 / %d KB' % (k, len(heads), len(new_lines), os.path.getsize(P)//1024))
for g in order:
    print(u'  %-28s %d' % (g, len(buckets.get(g, []))))
