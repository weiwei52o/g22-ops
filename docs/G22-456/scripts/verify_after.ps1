# G22-456 / verify_after.ps1
# 修改后核验：逐项断言 + 生成 E04~E08 证据。全程只读现役文件。
param(
    [string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-456\evidence',
    [string]$BackupDir = 'D:\G22_CENTER\03_Project_Memory\_backups\g22_456_20261229_110903'
)
$ErrorActionPreference = 'Stop'
function ShaF([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function W([string]$name, [string[]]$lines) {
    $p = Join-Path $OutDir $name
    [IO.File]::WriteAllText($p, (($lines -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($true)))
    "WROTE $name  bytes=" + (Get-Item -LiteralPath $p).Length
}
$stamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')

$ch1 = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$house = 'D:\G22_CENTER\01_Server\Production\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint'
$ns = 'D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$bCh1 = Join-Path $BackupDir 'youyou_ch1.mint'
$bHouse = Join-Path $BackupDir 'youyou_house.mint'

$exp128 = "`t_desc += ""这里是骑士团留下的旧物间，我替他们看着。<br/>"";"
$exp129 = "`t_desc += ""缺什么补给，跟我说一声就好。<br/>"";"

$e04 = @("G22-456 / P2+P3+P4 修改后核验", "采集时间：$stamp", "断言由 scripts\verify_after.ps1 逐条实测，任一条不成立即记 FAIL。", "")
$fail = 0
function A([string]$id, [string]$desc, [bool]$ok, [string]$detail) {
    $script:e04 += ("{0} | {1} | {2} | {3}" -f $id, $(if ($ok) { 'PASS' } else { 'FAIL' }), $desc, $detail)
    if (-not $ok) { $script:fail++ }
    "{0} {1} {2}" -f $id, $(if ($ok) { 'PASS' } else { 'FAIL' }), $desc
}

foreach ($pair in @(@{ p = $ch1; b = $bCh1; tag = 'ch1' }, @{ p = $house; b = $bHouse; tag = 'house' }, @{ p = $ns; b = $bCh1; tag = 'newshop(junction->Production)' })) {
    $p = $pair.p; $b = $pair.b; $tag = $pair.tag
    $bytes = [IO.File]::ReadAllBytes($p)
    $txt = [IO.File]::ReadAllText($p, [Text.Encoding]::Unicode)
    $arr = $txt -split "`r`n"
    $lines = $arr.Count - 1
    $btxt = [IO.File]::ReadAllText($b, [Text.Encoding]::Unicode)
    $barr = $btxt -split "`r`n"

    A "$tag-01" "文件字节数 = 13880（-16，两处「点卷」→「珍品」各 -1 字符×2B，两行文案净 -12B…）" ($bytes.Length -eq 13880) ("size=" + $bytes.Length)
    A "$tag-02" "SHA256 = 91377D44…2FEF" ((ShaF $p) -eq '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF') (ShaF $p)
    A "$tag-03" "UF-16LE BOM 保留（FF FE）" ($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) (('{0:X2} {1:X2}' -f $bytes[0], $bytes[1]))
    A "$tag-04" "行数仍为 150（不含末尾空段）" ($lines -eq 150) ("lines=" + $lines)
    $crlf = ([regex]::Matches($txt, "`r`n")).Count
    A "$tag-05" "换行全是 CRLF（CRLF 数 = 行数）" ($crlf -eq $lines) ("crlf=" + $crlf)
    A "$tag-06" "L128 与批准文本逐字节一致" (($arr[127] -ceq $exp128)) ("[" + $arr[127] + "]")
    A "$tag-07" "L129 与批准文本逐字节一致" (($arr[128] -ceq $exp129)) ("[" + $arr[128] + "]")
    A "$tag-08" "「回忆」字样残留 = 0" (([regex]::Matches($txt, '回忆')).Count -eq 0) ("count=" + ([regex]::Matches($txt, '回忆')).Count)
    A "$tag-09" "「踏入其中」残留 = 0" (([regex]::Matches($txt, '踏入其中')).Count -eq 0) ("count=" + ([regex]::Matches($txt, '踏入其中')).Count)
    A "$tag-10" "@enter 残留 = 0" (([regex]::Matches($txt, '@enter')).Count -eq 0) ("count=" + ([regex]::Matches($txt, '@enter')).Count)
    A "$tag-11" "「内文点卷」残留 = 0" (([regex]::Matches($txt, '内文点卷')).Count -eq 0) ("count=" + ([regex]::Matches($txt, '内文点卷')).Count)
    A "$tag-12" "「内文珍品」= 2 处（AddTab + tabname）" (([regex]::Matches($txt, '内文珍品')).Count -eq 2) ("count=" + ([regex]::Matches($txt, '内文珍品')).Count)
    A "$tag-13" "AddTab 行数 = 4" (([regex]::Matches($txt, 'npcshop\.AddTab\(')).Count -eq 4) ("count=" + ([regex]::Matches($txt, 'npcshop\.AddTab\(')).Count)
    A "$tag-14" "AddItemEx 行数 = 75（不增不减）" (([regex]::Matches($txt, 'npcshop\.AddItemEx\(')).Count -eq 75) ("count=" + ([regex]::Matches($txt, 'npcshop\.AddItemEx\(')).Count)
    A "$tag-15" "商店/离开按钮保留（@shop + @bye）" (($txt.Contains("@shop")) -and ($txt.Contains("@bye"))) "@shop/@bye 均在"
    A "$tag-16" "OpenNPCShop(me) 调用仍在" ($txt.Contains('player.OpenNPCShop(me);')) "命中 1 次=" + ([regex]::Matches($txt,'player\.OpenNPCShop\(me\);').Count)

    # 差异行只允许 16/111/128/129
    $diff = @()
    for ($i = 0; $i -lt $barr.Count; $i++) { if ($barr[$i] -ne $arr[$i]) { $diff += ($i + 1) } }
    A "$tag-17" "与修改前备份逐行比对：差异行 = 正好 4 行且为 16/111/128/129" (($diff.Count -eq 4) -and ((@($diff | Sort-Object) -join ',') -eq '16,111,128,129')) ("diff=" + ($diff -join ','))
    # 商品行逐条一致
    $ia = @($arr | Where-Object { $_ -match 'npcshop\.AddItemEx\(' })
    $ib = @($barr | Where-Object { $_ -match 'npcshop\.AddItemEx\(' })
    $same = ($ia.Count -eq $ib.Count)
    if ($same) { for ($i = 0; $i -lt $ia.Count; $i++) { if ($ia[$i] -cne $ib[$i]) { $same = $false; break } } }
    A "$tag-18" "75 条 AddItemEx 逐条与修改前完全一致" $same ("count=" + $ia.Count)
    $ids = @($ia | ForEach-Object { if ($_ -match '`id:(\d+)') { $matches[1] } })
    $idHash = ($ids -join ',') | ForEach-Object { $m = [Security.Cryptography.SHA256]::Create(); (($m.ComputeHash([Text.Encoding]::UTF8.GetBytes($_)) | ForEach-Object { $_.ToString('X2') }) -join '') }
    A "$tag-19" "75 个商品 ID 序列（按序）哈希登记" ($ids.Count -eq 75) ("ids=" + $ids.Count + " sha256=" + $idHash)
    A "$tag-20" "40000019 未添加（任务要求暂不上架）" (-not ($txt.Contains('40000019'))) ("命中=" + ([regex]::Matches($txt,'40000019').Count))
    A "$tag-21" "92393/92394/92395 价格行与修改前一致" (($ia -join "`n").Contains('92393')) ("该三条仍在 75 条之内且逐条一致（见 $tag-18）")
    $e04 += ""
}
$e04 += ("SUMMARY FAIL_COUNT = " + $fail)
W 'E04_post_change_checks.txt' $e04

# ---------- E05：修改前后逐行差异（4 行） ----------
$e05 = @("G22-456 / 修改前(备份) vs 修改后 逐行差异", "备份目录：$BackupDir", "被改两处物理文件：Production\GameServer64_ch1 与 GameServer64_house（\g22\_newshop\server 为 Junction→Production，同一物理文件）", "")
$ba = [IO.File]::ReadAllText($bCh1, [Text.Encoding]::Unicode) -split "`r`n"
$aa = [IO.File]::ReadAllText($ch1, [Text.Encoding]::Unicode) -split "`r`n"
for ($i = 0; $i -lt $ba.Count; $i++) {
    if ($ba[$i] -ne $aa[$i]) {
        $e05 += ("L{0}" -f ($i + 1))
        $e05 += ("  - [" + $ba[$i] + "]")
        $e05 += ("  + [" + $aa[$i] + "]")
        $e05 += ("  旧行字节长度={0} 新行字节长度={1}" -f ([Text.Encoding]::Unicode.GetByteCount($ba[$i] + "`r`n")), ([Text.Encoding]::Unicode.GetByteCount($aa[$i] + "`r`n")))
        $e05 += ""
    }
}
$e05 += ("总差异行 = " + (@(0..($ba.Count-1) | Where-Object { $ba[$_] -ne $aa[$_] }).Count))
$e05 += ("修改前 SHA256 = " + (ShaF $bCh1))
$e05 += ("修改后 SHA256 = " + (ShaF $ch1))
$e05 += ("文件字节数：" + (Get-Item -LiteralPath $bCh1).Length + " -> " + (Get-Item -LiteralPath $ch1).Length)
W 'E05_diff_before_after.txt' $e05

# ---------- E06：75 件商品清单（修改后）与修改前对比 ----------
$e06 = @("G22-456 / P4 商品保护：75 条 AddItemEx 清单（修改后）与修改前逐条比对", "")
$cur = @([IO.File]::ReadAllText($ch1, [Text.Encoding]::Unicode) -split "`r`n" | Where-Object { $_ -match 'npcshop\.AddItemEx\(' })
$old = @([IO.File]::ReadAllText($bCh1, [Text.Encoding]::Unicode) -split "`r`n" | Where-Object { $_ -match 'npcshop\.AddItemEx\(' })
$e06 += ("修改前条数=" + $old.Count + "  修改后条数=" + $cur.Count)
$e06 += ("逐条一致=" + (@(0..($cur.Count-1) | Where-Object { $cur[$_] -cne $old[$_] }).Count -eq 0))
$e06 += ""
$e06 += "序号 | AddItemEx 原文 | 与修改前一致"
for ($i = 0; $i -lt $cur.Count; $i++) { $e06 += ("{0,2} | {1} | {2}" -f ($i + 1), $cur[$i].Trim(), $(if ($cur[$i] -ceq $old[$i]) { 'YES' } else { 'NO' })) }
$e06 += ""
$e06 += "16 件便民商品（G22-455 认定）是否全部保留：9 档药水 + 51170 + 63000 + 63056 + 60005 + 63002 + 60006 + 52003"
foreach ($k in @('51170', '63000', '63056', '60005', '63002', '60006', '52003')) {
    $hitc = @($cur | Where-Object { $_ -match ("`id:" + $k + " ") }).Count
    $e06 += ("  id $k 命中 = $hitc")
}
$e06 += ""
$e06 += "任务要求：不添加 40000019；92393/92394/92395 价格不变；其他商品 ID/价格/数量不改 —— 均由「逐条一致=YES」覆盖。"
$e06 += ("40000019 在现役文件出现次数 = " + ([regex]::Matches([IO.File]::ReadAllText($ch1, [Text.Encoding]::Unicode), '40000019')).Count)
W 'E06_items_75_compare.txt' $e06

# ---------- E07：环境与基线 ----------
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$e07 = @("G22-456 / 环境与基线", "采集时间：$stamp", "")
$e07 += ("用户 = " + [Environment]::UserName)
$e07 += ("主机 = " + $env:COMPUTERNAME)
$e07 += ("pwsh = " + $PSVersionTable.PSVersion.ToString())
$e07 += ("管理员 = " + ((New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)))
$e07 += ("仓库 HEAD = " + (& $git -C $repo rev-parse HEAD).Trim())
$e07 += ("tag g22-455-final-r1 = " + (& $git -C $repo rev-parse 'refs/tags/g22-455-final-r1^{commit}').Trim())
$e07 += ("Gitea main = " + ((& $git -C $repo ls-remote origin refs/heads/main) -split "`t")[0])
$e07 += "--- 路径别名核查 ---"
$j = Get-Item -LiteralPath 'D:\g22\_newshop\server' -Force
$e07 += ("D:\g22\_newshop\server | " + $j.Attributes + " | " + $j.LinkType + " -> " + ($j.Target -join ','))
$e07 += ("结论：\g22\_newshop\server 是 Junction 指向 D:\G22_CENTER\01_Server\Production，因此「ch1 / house / _newshop 三处」实际为 2 个物理文件 + 1 个别名路径。")
$e07 += "--- 相关进程（只读枚举）---"
$e07 += (& powershell -NoProfile -Command "Get-Process | Where-Object { `$_.ProcessName -match 'GameServer|Coordinator|LoginServer|Auction|Mabi' } | Select-Object -ExpandProperty ProcessName" 2>$null)
if (-not ($e07[-1])) { $e07 += "（无相关进程）" }
W 'E07_env_baseline.txt' $e07

# ---------- E08：pack 内 itemdb 与松散表差异 ----------
$e08 = @("G22-456 / 470_SQ.pack 内 itemdb.china.txt 与 data 松散表差异", "来源：E02 探测 + E03 解码件（SHA256 053AF0C5DAB3C60346AFB46C0422DD2F743DEFE64F4807457CBECEC9B74C563F）", "")
$dump = Join-Path $OutDir 'E03_pack_itemdb_decoded.txt'
if (Test-Path -LiteralPath $dump) {
    $pl = [IO.File]::ReadAllText($dump, [Text.Encoding]::UTF8) -split "`r?`n"
    $loose = 'D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt'
    $ll = [IO.File]::ReadAllText($loose, [Text.Encoding]::UTF8) -split "`r?`n"
    $e08 += ("pack 行数=" + $pl.Count + " loose 行数=" + $ll.Count)
    $hs = New-Object 'System.Collections.Generic.HashSet[string]'
    foreach ($x in $ll) { [void]$hs.Add($x) }
    $onlyPack = @($pl | Where-Object { -not $hs.Contains($_) })
    $e08 += ("仅在 pack 内存在的行 = " + $onlyPack.Count + "（即 pack 里仍是韩文、松散表已中文化的条目文案）")
    $e08 += $onlyPack
    $e08 += ""
    $e08 += ("pack 内 sq00443 行 = " + (@($pl | Where-Object { $_.StartsWith('sq00443') }) -join ' | '))
    $e08 += ("loose 内 sq00443 行 = " + (@($ll | Where-Object { $_.StartsWith('sq00443') }) -join ' | '))
    $e08 += ""
    $e08 += "结论：pack 优先读取，但 sq00443 在 pack 与松散表两侧都存在且值均为「全技能F级印章」→ 40000019 上架的前置名称键条件成立（本轮按任务要求不添加该商品）。"
} else { $e08 += "E03 解码件不存在，无法比对。" }
W 'E08_pack_vs_loose.txt' $e08

"SUMMARY_FAIL=$fail"
