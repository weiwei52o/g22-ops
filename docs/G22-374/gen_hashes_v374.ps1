# G22-374 生成 HASHES.txt / SHA256SUMS.txt（只读计算，不写生产）
$ErrorActionPreference = 'Stop'
$d   = 'D:\G22_CENTER\07_Deploy\G22-374'
$pd  = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$v3  = 'D:\G22_CENTER\07_Deploy\G22-373\fix_v3\payload\gm'
$bk  = 'D:\G22_CENTER\07_Deploy\G22-373\rollback\v2_20261225_193115\gm'
$L = New-Object System.Collections.Generic.List[string]
function A($s) { $L.Add([string]$s) }
function FH($p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

A ("G22-374 HASHES.txt  —— v3 热修复部署前后 SHA256 对照  生成时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
A ""
A "[一] 生产三页（部署后 NOW / 回滚备份 v2 / 候选包 v3）"
foreach ($n in @('default.aspx','dl.aspx','dlzip.aspx')) {
  $p = Join-Path $pd $n; $i = Get-Item -LiteralPath $p
  A ("{0,-14} NOW     {1} {2,7} B  mtime={3}" -f $n, (FH $p), $i.Length, $i.LastWriteTime)
  $b = Join-Path $bk $n
  if (Test-Path -LiteralPath $b) { $bi = Get-Item -LiteralPath $b; A ("{0,-14} 回滚v2  {1} {2,7} B" -f '', (FH $b), $bi.Length) }
  $y = Join-Path $v3 $n
  if (Test-Path -LiteralPath $y) { $yi = Get-Item -LiteralPath $y; A ("{0,-14} 候选v3  {1} {2,7} B" -f '', (FH $y), $yi.Length) }
  A ""
}
A "[二] 未触碰的生产件（部署前后应一致）"
foreach ($n in @('RechargeAdmin.aspx','RechargeAdmin.aspx.cs')) {
  $p = Join-Path $pd $n
  if (Test-Path -LiteralPath $p) { $i = Get-Item -LiteralPath $p; A ("{0,-22} {1} {2} B  mtime={3}" -f $n, (FH $p), $i.Length, $i.LastWriteTime) }
}
A ""
A "[三] 交付物与脚本"
foreach ($f in @('REPORT.md','HASHES.txt','SHA256SUMS.txt','GIT_STATUS.txt','run_elevated_v3.ps1','postverify_elevated.ps1','probe_v3_http.ps1','AllowTest.cs','AllowTest.exe','gen_hashes_v374.ps1')) {
  $x = Join-Path $d $f
  if (Test-Path -LiteralPath $x) { $i = Get-Item -LiteralPath $x; A ("{0,-26} {1} {2,7} B" -f $f, (FH $x), $i.Length) }
  else { A ("{0,-26} （生成时尚未存在）" -f $f) }
}
A ""
A "[四] 373 侧被调用的部署脚本"
foreach ($f in @('apply_v3.ps1','rollback_v3.ps1')) {
  $x = Join-Path 'D:\G22_CENTER\07_Deploy\G22-373' $f
  $i = Get-Item -LiteralPath $x; A ("{0,-26} {1} {2,7} B" -f $f, (FH $x), $i.Length)
}
A ""
A "[五] EVIDENCE 逐件"
Get-ChildItem -LiteralPath (Join-Path $d 'EVIDENCE') -File | Sort-Object Name | ForEach-Object {
  A ("{0,-32} {1} {2,8} B" -f $_.Name, (FH $_.FullName), $_.Length)
}
A ""
A "[六] 说明"
A "- gm.pass 未轮换：24 B、SHA256 前 8 位 C754FC9A、mtime 2026/12/25 18:02:24，与部署前一致；不登记完整哈希、不含明文。"
A "- gm.allow.txt 未修改：243 B、E54FFEC851D8F623887269D579FF1853BAB87E51952BA3B2A245C5C7B2766711、mtime 18:03:21 未变。"
A "- 未改动：server_gmsecret ACL、web.config、Launcher、updates、数据库、IIS 绑定、五个 .bak_*。"
$L -join "`r`n" | Set-Content -LiteralPath (Join-Path $d 'HASHES.txt') -Encoding UTF8
Copy-Item -LiteralPath (Join-Path $d 'HASHES.txt') -Destination (Join-Path $d 'SHA256SUMS.txt') -Force
Write-Host ("HASHES.txt = " + (Get-Item (Join-Path $d 'HASHES.txt')).Length + " B")
