# G22-317 部署前静态预检（只读；正式服务运行中亦可执行）
# 覆盖：生产改前哈希 / 备份完整性 / staged 哈希 / 双服逐字节一致 /
#       编码与换行保持 / 按 patchspec 反向还原得到生产原文（证明只改了既定编辑点）/
#       括号平衡 / 模拟目录 deepcheck 与生产基线对照
# 本脚本不启停任何服务、不写生产文件；_sim 只是 data\db + data\script 的临时副本，跑完即删
param(
  [string]$Root = 'D:\G22_CENTER',
  [switch]$SkipDeepcheck
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib_patch.ps1"
$pwsh = 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe'
$dep = "$Root\07_Deploy\G22-317"
$srv = "$Root\01_Server\Production"
$dbCore = @('itemdb.xml', 'monster.xml', 'NPC.xml', 'Race.xml', 'DungeonDB2.xml', 'RandomItemSet.xml', 'PropDB.xml', 'RegionProperty.xml', 'RegionGraph.xml')
$man = Import-Csv "$dep\MANIFEST.csv"
$spec = Get-Content "$dep\patchspec.json" -Raw | ConvertFrom-Json
$fail = New-Object System.Collections.Generic.List[string]

Write-Host '== [1/6] 进程与端口快照（仅记录；停服硬门禁在 apply.ps1） =='
$procs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient|Auction|XMLDB|MabiMessenger|Authenticator|MabinogiCashShop|ClientD' }
if ($procs) { $procs | Select-Object ProcessName, Id | Format-Table -AutoSize | Out-String | Write-Host } else { Write-Host '当前无游戏服务进程' }
$ports = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 21020, 11022, 11031, 11033, 11110, 15001, 13001, 21000 }
if ($ports) { ($ports | Select-Object LocalAddress, LocalPort, OwningProcess | Sort-Object LocalPort | Format-Table -AutoSize | Out-String) | Write-Host } else { Write-Host '关键端口无监听' }

Write-Host '== [2/6] 生产六个文件 == MANIFEST.改前SHA256 =='
foreach ($r in $man) {
  if (-not (Test-Path -LiteralPath $r.部署目标)) { $fail.Add("生产文件缺失 $($r.部署目标)"); continue }
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -eq $r.改前SHA256) { Write-Host ('OK   {0} {1}' -f $r.服, $r.文件) } else { $fail.Add("改前哈希不符 $($r.服) $($r.文件) 实际=$h"); Write-Host ('FAIL {0} {1}' -f $r.服, $r.文件) }
}

Write-Host '== [3/6] 备份可用（存在 + 哈希 == 改前SHA256） =='
foreach ($r in $man) {
  if (-not (Test-Path -LiteralPath $r.备份路径)) { $fail.Add("备份缺失 $($r.备份路径)"); continue }
  $hb = (Get-FileHash -LiteralPath $r.备份路径 -Algorithm SHA256).Hash
  if ($hb -eq $r.改前SHA256) { Write-Host ('OK   备份 {0} {1}' -f $r.服, $r.文件) } else { $fail.Add("备份哈希不符 $($r.备份路径)") }
}

Write-Host '== [4/6] staged 哈希 + CH1/HOUSE 逐字节一致 =='
foreach ($r in $man) {
  $sp = Join-Path "$dep\staged\$($r.服)" $r.文件
  if (-not (Test-Path -LiteralPath $sp)) { $fail.Add("staged 缺失 $sp"); continue }
  $hs = (Get-FileHash -LiteralPath $sp -Algorithm SHA256).Hash
  if ($hs -eq $r.改后SHA256) { Write-Host ('OK   staged {0} {1}' -f $r.服, $r.文件) } else { $fail.Add("staged 哈希不符 $sp 实际=$hs") }
}
foreach ($n in ($man.文件 | Sort-Object -Unique)) {
  $a = [IO.File]::ReadAllBytes((Join-Path "$dep\staged\CH1" $n))
  $b = [IO.File]::ReadAllBytes((Join-Path "$dep\staged\HOUSE" $n))
  $same = ($a.Length -eq $b.Length)
  if ($same) { for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { $same = $false; break } } }
  if ($same) { Write-Host "OK   staged 双服一致 $n" } else { $fail.Add("staged 双服不一致 $n") }
}

Write-Host '== [5/6] 编码/换行保持 + 反向还原到生产原文 + 括号平衡 =='
foreach ($s in $spec) {
  $stgPath = Join-Path "$dep\staged\CH1" $s.文件
  $prodPath = (($man | Where-Object { $_.服 -eq 'CH1' -and $_.文件 -eq $s.文件 }).部署目标)
  $stg = Get-RawInfo $stgPath
  $prod = Get-RawInfo $prodPath
  $encOk = ($stg.Enc -eq $prod.Enc) -and ($stg.Enc -eq $s.编码)
  $eolOk = ($stg.Eol -eq $prod.Eol) -and ($stg.Eol -eq $s.换行)
  $ob = ([regex]::Matches($stg.Text, '\{')).Count; $cb = ([regex]::Matches($stg.Text, '\}')).Count
  $po = ([regex]::Matches($prod.Text, '\{')).Count; $pc = ([regex]::Matches($prod.Text, '\}')).Count
  $brOk = ($ob -eq $cb) -and (($ob - $po) -eq ($cb - $pc))
  $rev = Test-ReversePatch $stgPath $s.edits $prod.Bytes
  $ok = $encOk -and $eolOk -and $brOk -and $rev.ok
  Write-Host ('{0} {1} 编码={2}({3}) 换行={4}({5}) 括号 {6}/{7}→{8}/{9} 反向还原={10}' -f `
    $(if ($ok) { 'OK  ' } else { 'FAIL' }), $s.文件, $stg.Enc, $(if ($encOk) { '同原' } else { '不符' }), $stg.Eol, $(if ($eolOk) { '同原' } else { '不符' }), $po, $pc, $ob, $cb, $rev.msg)
  if (-not $ok) { $fail.Add("改动面异常 $($s.文件)：enc=$encOk eol=$eolOk brace=$brOk rev=$($rev.msg)") }
}

Write-Host '== [6/6] deepcheck：生产基线 vs 模拟目录（生产 + staged 覆盖） =='
if ($SkipDeepcheck) {
  Write-Host '已用 -SkipDeepcheck 跳过'
} else {
  $tool = "$Root\05_Tools\Scripts\_tools\g22_deepcheck.ps1"
  $baseOut = "$dep\_deepcheck_base"
  $simOut = "$dep\_deepcheck_sim"
  Write-Host '-- 基线：生产 CH1 --'
  & $pwsh -NoProfile -File $tool -Server "$srv\GameServer64_ch1" -OutDir $baseOut 2>&1 | Select-Object -Last 3 | Write-Host
  $simRoot = "$dep\_sim\GameServer64_ch1"
  if (Test-Path -LiteralPath "$dep\_sim") { Remove-Item -LiteralPath "$dep\_sim" -Recurse -Force }
  New-Item -ItemType Directory -Path "$simRoot\data\db" -Force | Out-Null
  foreach ($n in $dbCore) { Copy-Item -LiteralPath "$srv\GameServer64_ch1\data\db\$n" -Destination "$simRoot\data\db\$n" -Force }
  Write-Host '-- 复制 script 树到模拟目录（robocopy /MIR） --'
  $rc = Start-Process -FilePath 'robocopy.exe' -ArgumentList @("$srv\GameServer64_ch1\data\script", "$simRoot\data\script", '/MIR', '/NFL', '/NDL', '/NJH', '/NJS', '/R:1', '/W:1') -Wait -PassThru -NoNewWindow
  if ($rc.ExitCode -ge 8) { $fail.Add("robocopy 失败: $($rc.ExitCode)") }
  foreach ($r in $man) {
    if ($r.服 -ne 'CH1') { continue }
    Copy-Item -LiteralPath (Join-Path "$dep\staged\CH1" $r.文件) -Destination (Join-Path "$simRoot\data\script" $r.文件) -Force
    $hs = (Get-FileHash -LiteralPath (Join-Path "$simRoot\data\script" $r.文件) -Algorithm SHA256).Hash
    if ($hs -ne $r.改后SHA256) { $fail.Add("模拟目录覆盖失败 $($r.文件)") }
  }
  Write-Host '-- 模拟：生产 + staged --'
  & $pwsh -NoProfile -File $tool -Server $simRoot -OutDir $simOut 2>&1 | Select-Object -Last 3 | Write-Host
  function Get-Sum([string]$dir) {
    function Last([string]$pat) { Get-ChildItem $dir -Filter $pat -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1 }
    $d = Last 'deepcheck_2*.csv'; $g = Last 'dangling_2*.csv'; $s = Last 'struct_2*.csv'; $bm = Last 'badbom_2*.csv'
    return ('findings={0} 悬空行={1} 唯一文件={2} 结构={3} BOM={4}' -f `
        (Import-Csv $d.FullName | Measure-Object).Count, (Import-Csv $g.FullName | Measure-Object).Count, `
        (Import-Csv (Last 'dangling_by_file_2*.csv').FullName | Measure-Object).Count, `
        (Import-Csv $s.FullName | Measure-Object).Count, (Import-Csv $bm.FullName | Measure-Object).Count)
  }
  $sBase = Get-Sum $baseOut
  $sSim = Get-Sum $simOut
  Write-Host "基线  $sBase"
  Write-Host "模拟  $sSim"
  if ($sBase -ne $sSim) { $fail.Add("模拟与基线不一致：$sBase vs $sSim") }
  Remove-Item -LiteralPath "$dep\_sim" -Recurse -Force -ErrorAction SilentlyContinue
  Write-Host '（已清理模拟目录，D 盘占用已回落）'
}

if ($fail.Count) { Write-Host '== 预检 FAIL =='; $fail | ForEach-Object { Write-Host $_ }; exit 1 }
Write-Host '== 预检 PASS（静态）：可进入维护窗口执行 apply.ps1 =='
Write-Host '注意：预检 PASS 不等于部署成功，也不等于实机修复成功'
exit 0
