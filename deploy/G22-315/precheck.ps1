# G22-315 部署前四项核对（只读）：生产改前哈希 / 备份完整性 / staged 与 MANIFEST 一致 / 进程门禁
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER'
$dep  = "$root\07_Deploy\G22-315"
$bases = @{
  CH1   = "$root\01_Server\Production\GameServer64_ch1\data\script\FieldQuest"
  HOUSE = "$root\01_Server\Production\GameServer64_house\data\script\FieldQuest"
}
$man = Import-Csv "$dep\MANIFEST.csv"
$fail = New-Object System.Collections.Generic.List[string]

Write-Host '== [1/4] 进程门禁 =='
$procs = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient|Auction|XMLDB|MabiMessenger|Authenticator|MabinogiCashShop|redis-server|ClientD' }
if ($procs) { $procs | Select-Object ProcessName,Id | Format-Table -AutoSize | Out-String | Write-Host; $fail.Add('仍有游戏进程') } else { Write-Host 'OK 无相关进程' }
$ports = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 21020,11022,11110,15001,13001 }
if ($ports) { $ports | Out-String | Write-Host; $fail.Add('端口仍占用') } else { Write-Host 'OK 关键端口无监听' }

Write-Host '== [2/4] 生产十个文件 == MANIFEST.改前SHA256 =='
foreach ($r in $man) {
  $p = Join-Path $bases[$r.服] $r.文件
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  if ($h -eq $r.改前SHA256) { Write-Host ('OK   {0} {1}' -f $r.服, $r.文件) } else { $fail.Add("改前哈希不符 $($r.服) $($r.文件) 实际=$h"); Write-Host ('FAIL {0} {1}' -f $r.服, $r.文件) }
}

Write-Host '== [3/4] 备份完整性 =='
foreach ($r in $man) {
  if (-not (Test-Path -LiteralPath $r.备份路径)) { $fail.Add("备份缺失 $($r.备份路径)"); continue }
  $hb = (Get-FileHash -LiteralPath $r.备份路径 -Algorithm SHA256).Hash
  if ($hb -ne $r.改前SHA256) { $fail.Add("备份哈希不符 $($r.备份路径)") } else { Write-Host ('OK   备份 {0} {1}' -f $r.服, $r.文件) }
}
$bm = "$root\03_Project_Memory\_backups\20261224_131910\G22-315\manifest.txt"
Write-Host ('备份 manifest: ' + $(if (Test-Path $bm) { '存在 ' + (Get-Item $bm).Length + ' B' } else { '缺失' }))

Write-Host '== [4/4] staged 与 MANIFEST 一致 =='
foreach ($r in $man) {
  $sp = Join-Path "$dep\staged\$($r.服)" $r.文件
  if (-not (Test-Path -LiteralPath $sp)) { $fail.Add("staged 缺失 $sp"); continue }
  $hs = (Get-FileHash -LiteralPath $sp -Algorithm SHA256).Hash
  $src = [IO.File]::ReadAllBytes((Join-Path $bases[$r.服] $r.文件))
  $dst = [IO.File]::ReadAllBytes($sp)
  $diff = 0
  if ($src.Length -eq $dst.Length) { for ($i = 0; $i -lt $src.Length; $i++) { if ($src[$i] -ne $dst[$i]) { $diff++ } } }
  $ok = ($hs -eq $r.改后SHA256) -and ($src.Length -eq $dst.Length) -and ($diff -eq 1)
  if ($ok) { Write-Host ('OK   staged {0} {1} diff={2}' -f $r.服, $r.文件, $diff) } else { $fail.Add("staged 异常 $($r.服) $($r.文件) hash=$hs diff=$diff"); Write-Host ('FAIL staged {0} {1}' -f $r.服, $r.文件) }
}

if ($fail.Count) { Write-Host '== 预检 FAIL =='; $fail | ForEach-Object { Write-Host $_ }; exit 1 }
Write-Host '== 预检 PASS：可以执行 apply =='
exit 0
