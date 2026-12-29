# G22-456 / check.ps1  —— 交付前门禁（只读，不改生产）
# 每跑一次追加一个 RUN 段到 CHECK.log；全部断言 PASS 时退出码 0。
param(
    [string]$Root = 'D:\G22_CENTER\07_Deploy\G22-456',
    [string]$LogPath = 'D:\G22_CENTER\07_Deploy\G22-456\CHECK.log'
)
$ErrorActionPreference = 'Stop'
$ch1 = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$house = 'D:\G22_CENTER\01_Server\Production\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint'
$ns = 'D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$bkDir = 'D:\G22_CENTER\03_Project_Memory\_backups\g22_456_20261229_110903'
$pack = 'D:\G22_CENTER\02_Client\Client\package\470_SQ.pack'
$SHA_OLD = '8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2'
$SHA_NEW = '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF'
$SHA_PACK = '126FE3C8E0140FF3D083E7551ED38B8BC0E3192903F17A66D6BBCADEF1FF016A'
$exp128 = "`t_desc += ""这里是骑士团留下的旧物间，我替他们看着。<br/>"";"
$exp129 = "`t_desc += ""缺什么补给，跟我说一声就好。<br/>"";"

$results = @()
function T([string]$id, [string]$desc, $ok, [string]$detail = '') {
    $script:results += [pscustomobject]@{ Id = $id; Desc = $desc; Ok = [bool]$ok; Detail = $detail }
}
function Sha([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function Txt([string]$p) { [IO.File]::ReadAllText($p, [Text.Encoding]::Unicode) }

# ---- 1. 文件存在与哈希 ----
T 'C01' 'ch1 youyou.mint 存在' (Test-Path -LiteralPath $ch1) $ch1
T 'C02' 'house youyou.mint 存在' (Test-Path -LiteralPath $house) $house
T 'C03' 'newshop 路径（Junction）存在' (Test-Path -LiteralPath $ns) $ns
T 'C04' 'ch1 哈希 = 91377D44…' ((Sha $ch1) -eq $SHA_NEW) (Sha $ch1)
T 'C05' 'house 哈希 = 91377D44…' ((Sha $house) -eq $SHA_NEW) (Sha $house)
T 'C06' 'newshop（同体）哈希 = 91377D44…' ((Sha $ns) -eq $SHA_NEW) (Sha $ns)
T 'C07' 'ch1 字节 = 13880' ((Get-Item -LiteralPath $ch1).Length -eq 13880) ((Get-Item -LiteralPath $ch1).Length)
T 'C08' 'house 字节 = 13880' ((Get-Item -LiteralPath $house).Length -eq 13880) ((Get-Item -LiteralPath $house).Length)

# ---- 2. 文本内容 ----
foreach ($pr in @(@{ p = $ch1; t = 'ch1' }, @{ p = $house; t = 'house' })) {
    $p = $pr.p; $tn = $pr.t; $x = Txt $p; $a = $x -split "`r`n"; $n = $a.Count - 1
    T "$tn-09" "$tn 行数 = 150" ($n -eq 150) $n
    T "$tn-10" "$tn L128 = 批准文本" ($a[127] -ceq $exp128) $a[127]
    T "$tn-11" "$tn L129 = 批准文本" ($a[128] -ceq $exp129) $a[128]
    T "$tn-12" "$tn 内文珍品 = 2" (([regex]::Matches($x, '内文珍品')).Count -eq 2) ([regex]::Matches($x, '内文珍品').Count)
    T "$tn-13" "$tn 内文点卷 = 0" (([regex]::Matches($x, '内文点卷')).Count -eq 0) ([regex]::Matches($x, '内文点卷').Count)
    T "$tn-14" "$tn 回忆 = 0" (([regex]::Matches($x, '回忆')).Count -eq 0) ([regex]::Matches($x, '回忆').Count)
    T "$tn-15" "$tn 踏入其中 = 0" (([regex]::Matches($x, '踏入其中')).Count -eq 0) ([regex]::Matches($x, '踏入其中').Count)
    T "$tn-16" "$tn @enter = 0" (([regex]::Matches($x, '@enter')).Count -eq 0) ([regex]::Matches($x, '@enter').Count)
    T "$tn-17" "$tn AddTab = 4" (([regex]::Matches($x, 'npcshop\.AddTab\(')).Count -eq 4) ([regex]::Matches($x, 'npcshop\.AddTab\(').Count)
    T "$tn-18" "$tn AddItemEx = 75" (([regex]::Matches($x, 'npcshop\.AddItemEx\(')).Count -eq 75) ([regex]::Matches($x, 'npcshop\.AddItemEx\(').Count)
    T "$tn-19" "$tn 40000019 未添加" (-not $x.Contains('40000019')) ([regex]::Matches($x, '40000019').Count)
    T "$tn-20" "$tn @shop/@bye 按钮保留" ($x.Contains('@shop') -and $x.Contains('@bye')) '@shop,@bye'
    T "$tn-21" "$tn OpenNPCShop(me) 保留" ($x.Contains('player.OpenNPCShop(me);')) 'ok'
    $crlf = ([regex]::Matches($x, "`r`n")).Count
    T "$tn-22" "$tn 换行全 CRLF" ($crlf -eq $n) ("crlf=$crlf lines=$n")
    $by = [IO.File]::ReadAllBytes($p)
    T "$tn-23" "$tn UTF-16LE BOM 保留" ($by[0] -eq 0xFF -and $by[1] -eq 0xFE) (('{0:X2} {1:X2}' -f $by[0], $by[1]))
    # 与备份逐行比对
    $b = Txt (Join-Path $bkDir ($(if ($tn -eq 'ch1') { 'youyou_ch1.mint' } else { 'youyou_house.mint' })))
    $bb = $b -split "`r`n"
    $diff = @(0..($bb.Count - 1) | Where-Object { $bb[$_] -ne $a[$_] })
    $dstr = (($diff | ForEach-Object { $_ + 1 }) -join ',')
    T "$tn-24" "$tn 与备份差异行正好 16,111,128,129" ($dstr -eq '16,111,128,129') $dstr
    # 商品逐条一致
    $ia = @($a | Where-Object { $_ -match 'npcshop\.AddItemEx\(' })
    $ib = @($bb | Where-Object { $_ -match 'npcshop\.AddItemEx\(' })
    $same = ($ia.Count -eq 75 -and $ib.Count -eq 75)
    if ($same) { for ($i = 0; $i -lt 75; $i++) { if ($ia[$i] -cne $ib[$i]) { $same = $false; break } } }
    T "$tn-25" "$tn 75 条商品逐条与修改前一致" $same ("count=" + $ia.Count)
}

# ---- 3. 备份与回滚件 ----
foreach ($n in @('youyou_ch1.mint', 'youyou_house.mint', 'youyou_newshop.mint')) {
    $f = Join-Path $bkDir $n
    T ("C26-$n") ("备份件 $n 存在且哈希 = 8FC4DABA…") ((Test-Path -LiteralPath $f) -and ((Sha $f) -eq $SHA_OLD)) (Sha $f)
}
T 'C27' '备份清单 BACKUP_MANIFEST.txt 存在' (Test-Path -LiteralPath (Join-Path $bkDir 'BACKUP_MANIFEST.txt')) 'ok'

# ---- 4. 客户端 pack 未被修改 ----
T 'C28' '470_SQ.pack 存在' (Test-Path -LiteralPath $pack) $pack
T 'C29' '470_SQ.pack SHA256 未变（126FE3C8…）' ((Sha $pack) -eq $SHA_PACK) (Sha $pack)
T 'C30' '470_SQ.pack 字节 = 433536262' ((Get-Item -LiteralPath $pack).Length -eq 433536262) ((Get-Item -LiteralPath $pack).Length)
T 'C31' '470_SQ.pack 修改时间仍为 2026-12-27 15:12:00' ((Get-Item -LiteralPath $pack).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') -eq '2026-12-27 15:12:00') (Get-Item -LiteralPath $pack).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
T 'C32' 'E03 解码件哈希 = 053AF0C5…' ((Test-Path -LiteralPath (Join-Path $Root 'evidence\E03_pack_itemdb_decoded.txt')) -and ((Sha (Join-Path $Root 'evidence\E03_pack_itemdb_decoded.txt')) -eq '053AF0C5DAB3C60346AFB46C0422DD2F743DEFE64F4807457CBECEC9B74C563F')) 'E03'

# ---- 5. 服务与进程（未启停）----
$procs = @(Get-Process | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|Auction|Mabi' })
T 'C33' '无 G22 服务进程在跑' ($procs.Count -eq 0) ($procs.ProcessName -join ',')
$ports = @(Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 11000, 11001, 11002, 11003, 11004, 11005, 3306 })
T 'C34' '重点端口无监听（11000-11005/3306）' ($ports.Count -eq 0) ($ports.LocalPort -join ',')

# ---- 6. 未越界的写入 ----
$today = (Get-Date).Date.AddHours(11)
$w1 = @(Get-ChildItem -LiteralPath 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data' -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $today })
$w2 = @(Get-ChildItem -LiteralPath 'D:\G22_CENTER\01_Server\Production\GameServer64_house\data' -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $today })
T 'C35' 'ch1\data 下今天仅 youyou.mint 一个文件被改' (($w1.Count -eq 1) -and ($w1[0].Name -eq 'youyou.mint')) ($w1.FullName -join ';')
T 'C36' 'house\data 下今天仅 youyou.mint 一个文件被改' (($w2.Count -eq 1) -and ($w2[0].Name -eq 'youyou.mint')) ($w2.FullName -join ';')

# ---- 7. Git 边界 ----
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$st = & $git -C $repo status --porcelain
$prodChanges = @($st | Where-Object { $_ -match 'Production|01_Server' })
T 'C37' '仓库内无 Production 改动' ($prodChanges.Count -eq 0) ($prodChanges -join ';')
$oldTags = @('g22-455-final', 'g22-455-final-r1', 'g22-454-final-r2')
foreach ($tg in $oldTags) {
    $okTag = $true
    try { $null = (& $git -C $repo rev-parse "refs/tags/$tg^{commit}") } catch { $okTag = $false }
    T ("C38-" + $tg) "旧 tag $tg 仍存在（未被移动/删除）" $okTag ''
}

# ---- 8. 交付物完整性 ----
foreach ($doc in @('REPORT.md', 'CHANGELOG.md', 'EVIDENCE_MANIFEST.csv', 'ROLLBACK.md', 'FIX_PLAN.md')) {
    T ("C40-$doc") "交付文档 $doc 存在" (Test-Path -LiteralPath (Join-Path $Root $doc)) ''
}
T 'C41' 'evidence 目录 9 件证据齐全' ((@(Get-ChildItem -LiteralPath (Join-Path $Root 'evidence') -File | Where-Object { $_.Name -match '^E0[1-9]' }).Count) -eq 9) (@(Get-ChildItem -LiteralPath (Join-Path $Root 'evidence') -File).Count)
T 'C42' 'scripts 目录 7 支脚本齐全' ((@(Get-ChildItem -LiteralPath (Join-Path $Root 'scripts') -File -Filter '*.ps1').Count) -eq 7) (@(Get-ChildItem -LiteralPath (Join-Path $Root 'scripts') -File -Filter '*.ps1').Name -join ',')

# ---- 9. SHA256SUMS 全 MATCH ----
$sumFile = Join-Path $Root 'SHA256SUMS.txt'
$sumOk = $true; $sumBad = @(); $sumCount = 0
if (Test-Path -LiteralPath $sumFile) {
    foreach ($line in ([IO.File]::ReadAllLines($sumFile, [Text.Encoding]::UTF8))) {
        if (-not $line.Trim()) { continue }
        $parts = $line -split '\s+', 2
        if ($parts.Count -ne 2) { $sumOk = $false; continue }
        $exp = $parts[0]; $rel = $parts[1]
        $fp = Join-Path $Root ($rel -replace '/', '\')
        $sumCount++
        if (-not (Test-Path -LiteralPath $fp)) { $sumOk = $false; $sumBad += ("缺失:" + $rel); continue }
        if ((Sha $fp) -ne $exp) { $sumOk = $false; $sumBad += ("不符:" + $rel) }
    }
} else { $sumOk = $false; $sumBad += 'SHA256SUMS.txt 不存在' }
T 'C43' ("SHA256SUMS 全部 MATCH（$sumCount 条）") $sumOk ($sumBad -join ';')

# ---- 10. 报告口径（不得把未实测写成 PASS）----
$rep = [IO.File]::ReadAllText((Join-Path $Root 'REPORT.md'), [Text.Encoding]::UTF8)
T 'C44' 'REPORT 明确标注 NOT TESTED' ($rep.Contains('NOT TESTED')) 'ok'
T 'C45' 'REPORT 含 Junction 发现' ($rep.Contains('Junction')) 'ok'
T 'C46' 'REPORT 含 23 行韩文观察' ($rep.Contains('23 行')) 'ok'
T 'C47' 'REPORT 声明未上架 40000019' ($rep.Contains('40000019')) 'ok'

# ---- 汇总与写日志 ----
$fail = @($results | Where-Object { -not $_.Ok })
$pass = @($results | Where-Object { $_.Ok })
$stamp = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')
$runNo = 1
if (Test-Path -LiteralPath $LogPath) {
    $old = [IO.File]::ReadAllText($LogPath, [Text.Encoding]::UTF8)
    $runNo = ([regex]::Matches($old, '(?m)^RUN#\d+')).Count + 1
}
$blk = @()
$blk += ("=" * 78)
$blk += ("RUN#{0}  check.ps1  {1}" -f $runNo, $stamp)
$blk += ("主机={0} 用户={1} pwsh={2}" -f $env:COMPUTERNAME, [Environment]::UserName, $PSVersionTable.PSVersion.ToString())
$blk += ("=" * 78)
foreach ($r in $results) {
    $blk += ("[{0}] {1}  {2}{3}" -f $r.Id, $(if ($r.Ok) { 'PASS' } else { 'FAIL' }), $r.Desc, $(if ($r.Detail) { '  | ' + $r.Detail } else { '' }))
}
$blk += ""
$blk += ("汇总：{0} 条断言，PASS={1}，FAIL={2}" -f $results.Count, $pass.Count, $fail.Count)
foreach ($f in $fail) { $blk += ("  FAILED -> [" + $f.Id + "] " + $f.Desc) }
$blk += ("退出码 = " + $(if ($fail.Count -eq 0) { 0 } else { 1 }))
$blk += ""
$enc = New-Object Text.UTF8Encoding($true)
[IO.File]::AppendAllText($LogPath, (($blk -join "`r`n") + "`r`n"), $enc)
$blk | ForEach-Object { $_ }
exit $(if ($fail.Count -eq 0) { 0 } else { 1 })
