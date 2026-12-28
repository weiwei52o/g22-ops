# G22-443R P3-B：并发取号实测（无锁 vs 加锁候选方案）；全部在临时目录
#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$pwsh = 'C:\Users\youyou\AppData\Local\Doubao\User Data\sandbox_runtime\bases\443d029cf52a32ab98529bf54f395ce1\pwsh\pwsh.exe'
$root = 'D:\G22_CENTER\07_Deploy\G22-443R\sandbox\p3race'
if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
New-Item -ItemType Directory -Path $root -Force | Out-Null
$today = Get-Date -Format 'yyyyMMdd'
$res = @()
function Ok($id, $name, $pass, $detail) {
  $script:res += [pscustomobject]@{ 编号 = $id; 项目 = $name; 结果 = $(if ($pass) { 'PASS' } else { 'FAIL' }); 证据 = $detail }
  "【{0}】{1} :: {2}`n    {3}" -f $(if ($pass) { 'PASS' } else { 'FAIL' }), $id, $name, $detail
}
function Seed($reg) {
  $lines = @()
  foreach ($i in 1..3) { $lines += (@{ id = "CHG-$today-$('{0:D3}' -f $i)"; tag = "seed$i"; time = '2026-12-28 09:00:00.000' } | ConvertTo-Json -Compress) }
  [IO.File]::WriteAllText($reg, ($lines -join "`n") + "`n", (New-Object Text.UTF8Encoding($false)))
}
function ReadIds($reg) { @(Get-Content -LiteralPath $reg -Encoding utf8 | Where-Object { $_.Trim() } | ForEach-Object { ($_ | ConvertFrom-Json).id }) }

# ---- 场景 1：原始算法（无锁），3 进程并发 ----
$r1 = Join-Path $root 'race_nolock.jsonl'; Seed $r1
$procs = @()
foreach ($t in 1..3) {
  $procs += Start-Process -FilePath $pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-443R\p3_child_race.ps1', '-Reg', $r1, '-Tag', "nolock$t", '-SleepMs', '400') -PassThru -RedirectStandardOutput (Join-Path $root "out_nolock$t.txt")
}
$procs | Wait-Process -Timeout 90
$ids1 = ReadIds $r1
$dup1 = @($ids1 | Group-Object | Where-Object Count -gt 1)
Ok 'P3-1' '原始 Get-NextId 算法：3 并发进程取到重复 ID（复现竞态）' ($dup1.Count -gt 0) ("ids=" + ($ids1 -join ',') + " 重复=" + (($dup1 | ForEach-Object { "$($_.Name)x$($_.Count)" }) -join ';'))

# ---- 场景 2：加命名互斥体（候选修复），3 进程并发 ----
$r2 = Join-Path $root 'race_lock.jsonl'; Seed $r2
$lk = Join-Path $root 'lock2.tmp'
$procs = @()
foreach ($t in 1..3) {
  $procs += Start-Process -FilePath $pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-443R\p3_child_race.ps1', '-Reg', $r2, '-Tag', "lock$t", '-SleepMs', '400', '-LockFile', $lk) -PassThru -RedirectStandardOutput (Join-Path $root "out_lock$t.txt")
}
$procs | Wait-Process -Timeout 90
$ids2 = ReadIds $r2
$dup2 = @($ids2 | Group-Object | Where-Object Count -gt 1)
$nums2 = @($ids2 | ForEach-Object { [int]($_.Split('-')[-1]) } | Sort-Object -Unique)
Ok 'P3-2' '加互斥体后 3 并发进程 ID 全唯一且连续' (($dup2.Count -eq 0) -and ($nums2.Count -eq 6) -and ($nums2[-1] -eq 6)) ("ids=" + ($ids2 -join ','))

# ---- 场景 3：无锁下“读-写”间隔越长越必现（2000ms） ----
$r3 = Join-Path $root 'race_slow.jsonl'; Seed $r3
$procs = @()
foreach ($t in 1..2) {
  $procs += Start-Process -FilePath $pwsh -ArgumentList @('-NoProfile', '-File', 'D:\G22_CENTER\07_Deploy\G22-443R\p3_child_race.ps1', '-Reg', $r3, '-Tag', "slow$t", '-SleepMs', '2000') -PassThru -RedirectStandardOutput (Join-Path $root "out_slow$t.txt")
}
$procs | Wait-Process -Timeout 120
$ids3 = ReadIds $r3
$dup3 = @($ids3 | Group-Object | Where-Object Count -gt 1)
Ok 'P3-3' '无锁 + 长间隔：2 进程 100% 撞号（证明“无锁”而非“概率极低”）' ($dup3.Count -gt 0) ("ids=" + ($ids3 -join ','))

$res | Format-Table -AutoSize
$res | Export-Csv -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-443R\evidence\p3_concurrency.csv' -NoTypeInformation -Encoding utf8
"FAIL 数 = $(@($res | Where-Object 结果 -eq 'FAIL').Count) / $($res.Count)"
