# G22-317 verify：部署后核验（停服状态下执行，只读）
# 判据：六文件哈希 == 改后SHA256 / CH1 与 HOUSE 逐字节一致 / 反向还原可精确回到改前SHA256 /
#       deepcheck 与部署前基线完全一致（悬空 115、唯一文件 28、结构 79、BOM 944）
param(
  [string]$Root = 'D:\G22_CENTER',
  [switch]$SkipDeepcheck
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib_patch.ps1"
$pwsh = 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe'
$dep = "$Root\07_Deploy\G22-317"
$srv = "$Root\01_Server\Production"
$man = Import-Csv "$dep\MANIFEST.csv"
$spec = Get-Content "$dep\patchspec.json" -Raw | ConvertFrom-Json
$fail = New-Object System.Collections.Generic.List[string]

Write-Host '== [1/5] 部署后哈希 =='
foreach ($r in $man) {
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -eq $r.改后SHA256) { Write-Host ('OK   {0} {1}' -f $r.服, $r.文件) } else { $fail.Add("哈希不符 $($r.服) $($r.文件) 实际=$h"); Write-Host ('FAIL {0} {1}' -f $r.服, $r.文件) }
}

Write-Host '== [2/5] CH1 与 HOUSE 逐字节一致 =='
foreach ($n in ($man.文件 | Sort-Object -Unique)) {
  $a = [IO.File]::ReadAllBytes((($man | Where-Object { $_.服 -eq 'CH1' -and $_.文件 -eq $n }).部署目标))
  $b = [IO.File]::ReadAllBytes((($man | Where-Object { $_.服 -eq 'HOUSE' -and $_.文件 -eq $n }).部署目标))
  $same = ($a.Length -eq $b.Length)
  if ($same) { for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { $same = $false; break } } }
  if ($same) { Write-Host "OK   $n" } else { $fail.Add("双服不一致 $n"); Write-Host "FAIL $n" }
}

Write-Host '== [3/5] 只有既定编辑点被改动（按 patchspec 反向还原 == 改前字节） =='
foreach ($r in ($man | Where-Object { $_.服 -eq 'CH1' })) {
  $s = $spec | Where-Object { $_.文件 -eq $r.文件 }
  $bk = [IO.File]::ReadAllBytes($r.备份路径)
  if ((Get-Sha $bk) -ne $r.改前SHA256) { $fail.Add("备份被改动 $($r.备份路径)"); continue }
  $rev = Test-ReversePatch $r.部署目标 $s.edits $bk
  if ($rev.ok) { Write-Host ('OK   {0} 逐字节还原成功（编码 {1} 换行 {2}）' -f $r.文件, $rev.enc, $rev.eol) }
  else { $fail.Add("反向还原失败 $($r.文件)：$($rev.msg)"); Write-Host ('FAIL {0} {1}' -f $r.文件, $rev.msg) }
}

Write-Host '== [4/5] deepcheck（生产 CH1）与基线对照 =='
if ($SkipDeepcheck) { Write-Host '已用 -SkipDeepcheck 跳过' }
else {
  $tool = "$Root\05_Tools\Scripts\_tools\g22_deepcheck.ps1"
  $afterOut = "$dep\_deepcheck_after"
  & $pwsh -NoProfile -File $tool -Server "$srv\GameServer64_ch1" -OutDir $afterOut 2>&1 | Select-Object -Last 3 | Write-Host
  function Get-Sum([string]$dir) {
    function Last([string]$pat) { Get-ChildItem $dir -Filter $pat -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1 }
    return ('findings={0} 悬空行={1} 唯一文件={2} 结构={3} BOM={4}' -f `
        (Import-Csv (Last 'deepcheck_2*.csv').FullName | Measure-Object).Count, `
        (Import-Csv (Last 'dangling_2*.csv').FullName | Measure-Object).Count, `
        (Import-Csv (Last 'dangling_by_file_2*.csv').FullName | Measure-Object).Count, `
        (Import-Csv (Last 'struct_2*.csv').FullName | Measure-Object).Count, `
        (Import-Csv (Last 'badbom_2*.csv').FullName | Measure-Object).Count)
  }
  if (Test-Path -LiteralPath "$dep\_deepcheck_base") {
    $sBase = Get-Sum "$dep\_deepcheck_base"
    $sAft = Get-Sum $afterOut
    Write-Host "基线  $sBase"
    Write-Host "改后  $sAft"
    if ($sBase -ne $sAft) { $fail.Add("deepcheck 与基线不一致：$sBase vs $sAft") }
  } else { Write-Host '基线目录缺失，跳过对照（不算通过也不算失败，请在报告中如实记录）' }
}

Write-Host '== [5/5] 进程与端口状态 =='
$proc = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -match 'GameServer|Coordinator|LoginServer|NpcClient' }
if ($proc) { $proc | Select-Object ProcessName, Id | Format-Table -AutoSize | Out-String | Write-Host } else { Write-Host '当前无游戏服务进程（尚未启动，符合停服部署预期）' }

if ($fail.Count) { Write-Host '== 结果：FAIL =='; $fail | ForEach-Object { Write-Host $_ }; exit 1 }
Write-Host '== 结果：PASS（静态部署核验）=='
Write-Host '提醒：这只是「文件已正确落盘」，不是「服务启动成功」，更不是「实机修复成功」'
exit 0
