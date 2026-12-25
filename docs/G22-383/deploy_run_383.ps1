# G22-383 正式部署执行器（需管理员；串联：预检 -> apply DRY-RUN -> apply -Commit -> 部署后只读核对）
# 不启停服务、不回收应用池、不读改 gm.pass、不改 ACL / 状态目录 / 白名单 / 数据库
$ErrorActionPreference = 'Stop'
$d   = '<DEPLOY-ROOT>\G22-383'
$p   = '<SERVER-ROOT>\wwwroot\web\gm'
$s   = '<JUNCTION-SERVER>\server_gmsecret'
$ev  = Join-Path $d 'EVIDENCE'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$L = New-Object System.Collections.Generic.List[string]
function W($t){ $script:L.Add([string]$t) }
function SH($f){ if (Test-Path -LiteralPath $f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash } else { 'MISSING' } }

$isAdmin = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
W "G22-383 正式部署执行器  开始 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  IsAdmin=$isAdmin"
W ''

# ============ 阶段 0：部署前只读核对 ============
W '==== 阶段0 部署前只读核对 ===='
foreach ($f in 'default.aspx','dl.aspx','dlzip.aspx') {
  $i = Get-Item -LiteralPath (Join-Path $p $f)
  W ("  {0}  {1}  {2} B  {3}" -f $f, (SH $i.FullName), $i.Length, $i.LastWriteTime)
}
$sumBad = 0; $sumN = 0
foreach ($ln in (Get-Content -LiteralPath (Join-Path $d 'SHA256SUMS.txt'))) {
  if ($ln -match '^([0-9A-Fa-f]{64})\s+\d+ B\s+(.+)$') {
    $h = $matches[1].ToUpper(); $rel = $matches[2].Trim()
    $fp = Join-Path $d $rel
    if (Test-Path -LiteralPath $fp) { $sumN++; if ((SH $fp) -ne $h) { $sumBad++; W "  MISMATCH $rel" } }
    else { $sumBad++; W "  MISSING  $rel" }
  }
}
W "  SHA256SUMS 校验：条目=$sumN 异常=$sumBad"
W '  --- _gmfail ACL ---'
(& icacls (Join-Path $s '_gmfail') 2>&1) | ForEach-Object { W ("    " + $_) }
$st = Join-Path $s '_gmfail\state.tsv'
if (Test-Path -LiteralPath $st) {
  $si = Get-Item -LiteralPath $st
  W ("  state.tsv 存在 {0} B 行数={1}" -f $si.Length, @(Get-Content -LiteralPath $st).Count)
  W ("  state.tsv SHA256={0}" -f (SH $st))
} else { W '  state.tsv 不存在（空状态）' }
$lg = Get-Item -LiteralPath (Join-Path $s '_gm_auth.log')
$lgLines = @(Get-Content -LiteralPath $lg.FullName)
W ("  _gm_auth.log {0} B 行数={1}  末行时间={2}" -f $lg.Length, $lgLines.Count, $lg.LastWriteTime)
W ("  _gm_auth.log SHA256={0}" -f (SH $lg.FullName))
foreach ($r in @('gm.pass','gm.allow.txt')) {
  $f = Join-Path $s $r
  if (Test-Path -LiteralPath $f) { $i = Get-Item -LiteralPath $f; W ("  {0} {1} B  LastWrite {2}（仅元数据，不读内容）" -f $r, $i.Length, $i.LastWriteTime) }
}
$w3 = Get-Service W3SVC
W ("  W3SVC={0}  StartType={1}" -f $w3.Status, $w3.StartType)
W ("  生产目录 web\gm 文件数={0}（不含新增/删除）" -f (Get-ChildItem -LiteralPath $p -File).Count)
foreach ($u in '/gm/default.aspx','/gm/dl.aspx','/gm/dlzip.aspx') {
  try { $r = Invoke-WebRequest ('http://<HOST>:<PORT>' + $u) -UseBasicParsing -TimeoutSec 30; W ("  GET {0} -> {1}  {2} B" -f $u, $r.StatusCode, $r.RawContentLength) }
  catch { W ("  GET {0} -> ERROR {1}" -f $u, $_.Exception.Message) }
}
W ''

# ============ 阶段 1：apply DRY-RUN ============
W '==== 阶段1 apply_383.ps1 DRY-RUN ===='
$dry = (& pwsh -NoProfile -ExecutionPolicy Bypass -File (Join-Path $d 'apply_383.ps1') 2>&1) | Out-String
$dryExit = $LASTEXITCODE
W $dry.TrimEnd()
W "  DRY-RUN exit=$dryExit"
if ($dryExit -ne 0) { W '  DRY-RUN FAIL -> 中止，不写入'; $L -join "`r`n" | Set-Content -LiteralPath (Join-Path $ev "09-deploy-run-$stamp.txt") -Encoding utf8; exit 11 }
W ''

# ============ 阶段 2：apply -Commit ============
W '==== 阶段2 apply_383.ps1 -Commit ===='
$cm = (& pwsh -NoProfile -ExecutionPolicy Bypass -File (Join-Path $d 'apply_383.ps1') -Commit 2>&1) | Out-String
$cmExit = $LASTEXITCODE
W $cm.TrimEnd()
W "  COMMIT exit=$cmExit"
if ($cmExit -ne 0) { W '  COMMIT FAIL -> 立即按 ROLLBACK_PLAN 回滚'; $L -join "`r`n" | Set-Content -LiteralPath (Join-Path $ev "09-deploy-run-$stamp.txt") -Encoding utf8; exit 12 }
W ''

# ============ 阶段 3：部署后只读核对 ============
W '==== 阶段3 部署后只读核对 ===='
$Cand = @{
  'default.aspx' = '5FB3E284（前 8 位；完整值仅本地保留）'
  'dl.aspx'      = '7F25F14A（前 8 位；完整值仅本地保留）'
  'dlzip.aspx'   = 'A170C51D（前 8 位；完整值仅本地保留）'
}
$hOk = 0
foreach ($k in $Cand.Keys) {
  $h = SH (Join-Path $p $k); $i = Get-Item -LiteralPath (Join-Path $p $k)
  $ok = ($h -eq $Cand[$k]); if ($ok) { $hOk++ }
  W ("  {0} {1}  {2}  {3} B" -f $(if($ok){'PASS'}else{'FAIL'}), $k, $h, $i.Length)
}
W "  三页哈希命中候选值=$hOk/3"
W '  --- _gmfail ACL（部署后，应与部署前一致）---'
(& icacls (Join-Path $s '_gmfail') 2>&1) | ForEach-Object { W ("    " + $_) }
W ('  state.tsv: ' + $(if (Test-Path -LiteralPath $st) { "存在 $((Get-Item -LiteralPath $st).Length) B 行数=$(@(Get-Content -LiteralPath $st).Count)" } else { '不存在（空状态，符合预期）' }))
$lg2 = Get-Item -LiteralPath $lg.FullName
W ("  _gm_auth.log {0} B 行数={1}（部署前后行数变化应仅来自真实访问）" -f $lg2.Length, @(Get-Content -LiteralPath $lg2.FullName).Count)
$w3b = Get-Service W3SVC
W ("  W3SVC={0}（未启停/未回收）" -f $w3b.Status)
foreach ($u in '/gm/default.aspx','/gm/dl.aspx','/gm/dlzip.aspx') {
  try {
    $r = Invoke-WebRequest ('http://<HOST>:<PORT>' + $u) -UseBasicParsing -TimeoutSec 30
    $bad = ($r.Content -match 'Server Error|Compilation Error|Parser Error|Exception Details')
    W ("  GET {0} -> {1}  {2} B  编译错误文本={3}" -f $u, $r.StatusCode, $r.RawContentLength, $bad)
  } catch { W ("  GET {0} -> ERROR {1}" -f $u, $_.Exception.Message) }
}
W ''
W "执行器结束 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$L -join "`r`n" | Set-Content -LiteralPath (Join-Path $ev "09-deploy-run-$stamp.txt") -Encoding utf8
exit 0
