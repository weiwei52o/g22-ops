<#
  刷新 G20/G22 魔改知识档案 的「## 索引」区块。
  用法：
    & 'D:\g22\_tools\刷新知识档案索引.ps1'            # 重建索引
    & 'D:\g22\_tools\刷新知识档案索引.ps1' -DryRun    # 只打印统计，不改文件

  要点：
  1. 只认「## 」二级标题，跳过 ``` 围栏里的伪标题；
  2. 紧跟条目出现的「1. / 2. / 3.」是条目内部小节（如 REV207 下），不进索引，但会在索引头注明数量；
  3. 行号用迭代法收敛到真实行号（索引自身改长改短都会影响行号）；
  4. 分类 = 关键词首次命中，规则顺序有意为之。
#>
param(
  [string]$Path = 'D:\g20s2\docs\G20魔改知识档案.md',
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$enc = New-Object System.Text.UTF8Encoding($false)

$rules = @(
  @{ Name = '逆向 / 协议 / 反汇编 / 二进制补丁';      Keys = @('REV1','REV2','REV0','脱壳','反编译','导出符号','虚表','RTTI','IAT','Mint','ESL','OEP','二进制','补丁落地','线网','报文','opcode','8002','21020','21000','CBody','CActor','CRenderer','CFileSystem','密钥','握手','MT19937','解码') },
  @{ Name = '客户端 / pack / 美术 / UI / 渲染';       Keys = @('pack','立绘','天空','字体','登录背景','登录界面','登录图','色板','建角','试穿','UI','界面','图标','美术','表情','换肤','petracedesc','名字表','问号','闪退','客户端资源','DXVK','d3d9','渲染','宠物表','改包','散文件','data 覆盖','白格子','种族选择','书本','攻略','双端') },
  @{ Name = '启动器 / 授权 / 下载 / 更新通道';       Keys = @('启动器','启动门','授权码','令牌','下载','网关','更新清单','清单验签','版本推进','dl.ashx','Launcher','清授权','群发','外发包','检查更新','按块增量','块级') },
  @{ Name = '商城 / 充值 / 订单 / 商品卡';           Keys = @('商城','充值','订单','商品','宠物卡','伙伴卡','会员','踏雪','点券','卡密','VIP','webshop','限购','核销') },
  @{ Name = '网站 / IIS / 页面 / GM 后台';            Keys = @('后台','IIS','网站','aspx','网页','页面','留言板','排行榜','Redis','注册','Register','改密','编码','wwwroot','详情页','待核销','确认页','点数条','顶栏','广告','今日内容','入口','协议','获奖记录','荣耀榜','UrlsServer','布告板','兼职','面包屑','游戏设定','购买成功') },
  @{ Name = '副本 / 任务 / Dungeon';                 Keys = @('副本','试炼场','影子任务','任务板','Dungeon','dungeon','蜘蛛丝','日常本','刷怪','puzzle','AllocMonster','怪物组') },
  @{ Name = 'NPC / 银行 / 角色';                     Keys = @('NPC','Npc','银行','NPCAccount','npc001','银行栏位','角色卡','创建宠物','CreateShop','DevCat','雪娜','Shena','死链','NPCScriptLink') },
  @{ Name = '技能 / 经验 / 倍率';                    Keys = @('技能','修炼','经验','倍率','采集','休息','才能','subflag') },
  @{ Name = '数据库 / 备份 / 维护';                  Keys = @('数据库','索引维护','备份','瘦身','sqlcmd','sqlbak','Express','存储过程','_bak_','空间清理','内存采样','体检脚本','日备') },
  @{ Name = '服务端 / 启动 / 端口 / 进程 / 崩溃';    Keys = @('服务端','端口','进程','崩溃','启动','绑核','绑定','噪音','日志','登录服','房屋服','协调服','信使','Messenger','公告','涂鸦','城堡','Castle','NpcClient','回档','开服','server_yd','一份化','版本回退','50065','50058','50057') },
  @{ Name = '道具 / 物品 / 经济 / 政策';             Keys = @('道具','物品','掉点券','经济','平衡','金币','奖励','福利','政策','签到','宴会','限时') },
  @{ Name = '档案 / 工具 / 体系（Skill / 台账）';     Keys = @('TOOL-','AUDIT-','FIX-','VERIFY-','DIAG-','Skill','skill','知识档案','台账','永久记忆','体系建设','体检','工具补齐','冒烟') }
)
function Get-Cat([string]$t) {
  foreach ($r in $rules) { foreach ($k in $r.Keys) { if ($t.IndexOf($k,[StringComparison]::OrdinalIgnoreCase) -ge 0) { return $r.Name } } }
  return '其他 / 未分类'
}

# ---------- 读文件、切出 head / 旧索引 / body ----------
$all = [IO.File]::ReadAllLines($Path, [Text.Encoding]::UTF8)
$idxS = -1
for ($i=0; $i -lt $all.Count; $i++) { if ($all[$i] -match '^##\s*索引') { $idxS = $i; break } }
if ($idxS -lt 0) { throw '没找到「## 索引」标题，先手工确认文件结构' }
$idxE = $all.Count
for ($j=$idxS+1; $j -lt $all.Count; $j++) { if ($all[$j] -match '^##\s+\S') { $idxE = $j; break } }

$head = @($all[0..($idxS-1)])
while ($head.Count -gt 0 -and $head[-1].Trim() -eq '') { $head = @($head[0..($head.Count-2)]) }
if ($head[-1].Trim() -ne '---') { $head += '---' }
$body = @()
if ($idxE -lt $all.Count) {
  $body = @($all[$idxE..($all.Count-1)])
  while ($body.Count -gt 0 -and $body[0].Trim() -eq '') { $body = @($body[1..($body.Count-1)]) }
}

# ---------- 挑条目 ----------
$entries = New-Object System.Collections.ArrayList
$skipped = New-Object System.Collections.ArrayList
$inFence = $false; $lastTitle = ''
for ($i=0; $i -lt $body.Count; $i++) {
  $ln = $body[$i]
  if ($ln -match '^\s*```') { $inFence = -not $inFence; continue }
  if ($inFence) { continue }
  if ($ln -match '^##\s+\S') {
    $t = ($ln -replace '^##\s+','').Trim()
    if ($t -match '^索引') { continue }
    if ($t -match '^\d[\.\u3001]\s+\S' -and $lastTitle -match '^(REV|§?REV)') { [void]$skipped.Add($t); continue }
    [void]$entries.Add([pscustomobject]@{ T=$t; Cat=(Get-Cat $t) })
    $lastTitle = $t
  }
}

# ---------- 生成索引（行号由外部传入的映射决定） ----------
function New-Index($ents, $lineOf, [int]$skippedCount) {
  $sb = New-Object System.Text.StringBuilder
  $stamp = Get-Date -Format 'yyyy-MM-dd HH:mm'
  [void]$sb.AppendLine("## 索引（自动生成 · $stamp · 共 $($ents.Count) 条）")
  [void]$sb.AppendLine('')
  [void]$sb.AppendLine('> 由 `D:\g22\_tools\刷新知识档案索引.ps1` 生成，**不要手改**；档案新增或改名后重跑一次即可。')
  [void]$sb.AppendLine('> 行号是真实行号。历史编号不重排，避免"第 N 条"这个口头锚点失效；找内容也可直接搜条目号。')
  [void]$sb.AppendLine("> 另有 $skippedCount 个条目内部编号小节（如 REV207 下的「1. 关键前提」）未入索引，属正常。")
  [void]$sb.AppendLine('')
  $order = @(); foreach ($r in $rules) { if ($ents.Cat -contains $r.Name) { $order += $r.Name } }
  if ($ents.Cat -contains '其他 / 未分类') { $order += '其他 / 未分类' }
  foreach ($cat in $order) {
    $grp = @($ents | Where-Object { $_.Cat -eq $cat })
    [void]$sb.AppendLine("### $cat（$($grp.Count) 条）")
    [void]$sb.AppendLine('')
    foreach ($e in $grp) { [void]$sb.AppendLine("- L$($lineOf[$e.T]) · $($e.T)") }
    [void]$sb.AppendLine('')
  }
  return @($sb.ToString().TrimEnd() -split "`r?`n")
}

# ---------- 迭代收敛真实行号 ----------
$lineOf = @{}
foreach ($e in $entries) { $lineOf[$e.T] = 0 }
$idxLines = New-Index $entries $lineOf $skipped.Count
for ($iter=1; $iter -le 5; $iter++) {
  $cand = [System.Collections.ArrayList]::new()
  foreach ($l in $head) { [void]$cand.Add($l) }
  [void]$cand.Add('')
  foreach ($l in $idxLines) { [void]$cand.Add($l) }
  [void]$cand.Add('')
  foreach ($l in $body) { [void]$cand.Add($l) }
  # 在候选里定位每条的真实行号
  $newMap = @{}; $inF = $false
  for ($i=0; $i -lt $cand.Count; $i++) {
    $l = $cand[$i]
    if ($l -match '^\s*```') { $inF = -not $inF; continue }
    if ($inF) { continue }
    if ($l -match '^##\s+\S') {
      $t = ($l -replace '^##\s+','').Trim()
      if ($t -match '^索引') { continue }
      if (-not $newMap.ContainsKey($t) -and $entries.T -contains $t) { $newMap[$t] = $i + 1 }
    }
  }
  $changed = $false
  foreach ($k in @($lineOf.Keys)) { if ($lineOf[$k] -ne $newMap[$k]) { $changed = $true } }
  $lineOf = $newMap
  if (-not $changed -and $iter -gt 1) { break }
  $idxLines = New-Index $entries $lineOf $skipped.Count
}
$final = [System.Collections.ArrayList]::new()
foreach ($l in $head) { [void]$final.Add($l) }
[void]$final.Add('')
foreach ($l in $idxLines) { [void]$final.Add($l) }
[void]$final.Add('')
foreach ($l in $body) { [void]$final.Add($l) }

if ($DryRun) {
  "条目数: $($entries.Count)　索引行数: $($idxLines.Count)　预计总行数: $($final.Count)"
  $entries | Group-Object Cat | Sort-Object Count -Descending | ForEach-Object { "  $($_.Name): $($_.Count)" }
  "--- 抽样 ---"
  $idxLines | Select-Object -Skip 5 -First 6
  return
}

[IO.File]::WriteAllLines($Path, [string[]]$final, $enc)
"条目数: $($entries.Count)　索引行数: $($idxLines.Count)　总行数: $($final.Count)　大小: $((Get-Item $Path).Length)"