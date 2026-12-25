# G22-382 部署后验收（只读 + 离线单元测试；绝不触发生产锁定、不启停服务）
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-382'
$Ev = Join-Path $Out 'EVIDENCE'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok, $msg) { $script:rows.Add('  ' + $(if ($ok) { 'PASS' } else { 'FAIL' }) + '  ' + $msg); if (-not $ok) { $script:fail++ } }
function Note($msg) { $script:rows.Add('  NOTE  ' + $msg) }

$gm = '<SERVER-ROOT>\wwwroot\web\gm'
$sec = '<JUNCTION-SERVER>\server_gmsecret'
$CAND = @{
  'default.aspx' = '1FB1F854（前 8 位；完整值仅本地保留）'
  'dl.aspx'      = '6DC589E5（前 8 位；完整值仅本地保留）'
  'dlzip.aspx'   = '081C776F（前 8 位；完整值仅本地保留）'
}
$rows.Add("G22-382 部署后验收  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  IsAdmin=" + (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
$rows.Add('')

$rows.Add('---- A. 三页生产哈希 = 候选登记值 ----')
foreach ($k in $CAND.Keys) {
  $p = Join-Path $gm $k
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  Chk ($h -eq $CAND[$k]) "$k  $((Get-Item -LiteralPath $p).Length) B  $($h.Substring(0,16))…"
}
$rows.Add('')

$rows.Add('---- B. _gmfail 与 state.tsv ACL ----')
$stDir = Join-Path $sec '_gmfail'
$stFile = Join-Path $stDir 'state.tsv'
Chk (Test-Path -LiteralPath $stDir) '_gmfail 目录存在'
Chk (Test-Path -LiteralPath $stFile) 'state.tsv 存在'
$aclDir = if (Test-Path $stDir) { (& icacls $stDir 2>&1 | Out-String) } else { '' }
$aclFile = if (Test-Path $stFile) { (& icacls $stFile 2>&1 | Out-String) } else { '' }
$rows.Add('  [_gmfail]')
$aclDir.Trim() -split "`r?`n" | ForEach-Object { $rows.Add('    ' + $_.Trim()) }
$rows.Add('  [state.tsv]')
$aclFile.Trim() -split "`r?`n" | ForEach-Object { $rows.Add('    ' + $_.Trim()) }
Chk ($aclDir -match 'NT AUTHORITY\\SYSTEM:\(OI\)\(CI\)\(F\)') '_gmfail: SYSTEM 完全控制'
Chk ($aclDir -match 'BUILTIN\\Administrators:\(OI\)\(CI\)\(F\)') '_gmfail: Administrators 完全控制'
Chk ($aclDir -match 'IIS APPPOOL\\DefaultAppPool:\(OI\)\(CI\)\(M\)') '_gmfail: DefaultAppPool 修改（仅此子目录）'
Chk ($aclDir -match 'BUILTIN\\IIS_IUSRS:\(OI\)\(CI\)\(RX\)') '_gmfail: IIS_IUSRS 只读'
Chk (-not ($aclDir -match 'IIS APPPOOL\\DefaultAppPool:\(OI\)\(CI\)\(F\)')) '_gmfail: 未给 DefaultAppPool 完全控制'
Chk ($aclFile -match 'IIS APPPOOL\\DefaultAppPool:\(M\)') 'state.tsv: DefaultAppPool 仅修改（文件级，无继承标记）'
Chk (-not ($aclFile -match 'IIS APPPOOL\\DefaultAppPool:\(F\)')) 'state.tsv: DefaultAppPool 无完全控制'
$rows.Add('')

$rows.Add('---- C. 父目录 server_gmsecret ACL 与部署前一致 ----')
$aclParent = (& icacls $sec 2>&1 | Out-String).Trim()
$aclParent -split "`r?`n" | ForEach-Object { $rows.Add('    ' + $_.Trim()) }
Chk ($aclParent -match 'IIS APPPOOL\\DefaultAppPool:\(OI\)\(CI\)\(R\)') '父目录: DefaultAppPool 仍为只读'
Chk (-not ($aclParent -match 'IIS APPPOOL\\DefaultAppPool:\(OI\)\(CI\)\(M\)')) '父目录: 未新增写权限'
Chk (-not ($aclParent -match 'IIS APPPOOL\\DefaultAppPool:\(OI\)\(CI\)\(F\)')) '父目录: 未出现完全控制'
$rows.Add('')

$rows.Add('---- D. 状态文件可读写 ----')
if (Test-Path $stFile) {
  $len = (Get-Item -LiteralPath $stFile).Length
  $rows.Add("  state.tsv 当前 $len B")
  try { $null = [IO.File]::ReadAllText($stFile); Chk $true '管理员会话可读 state.tsv' } catch { Chk $false ('读取失败: ' + $_.Exception.Message) }
  Note '写权限只能由 DefaultAppPool 验证；本脚本不写入生产状态文件（避免影响计数）'
}
$rows.Add('')

$rows.Add('---- E. 入口 GET（无副作用，不带 Cookie / 不带参数）----')
$urls = @(
  'http://<HOST>:<PORT>/gm/default.aspx',
  'http://<HOST>:<PORT>/gm/dl.aspx',
  'http://<HOST>:<PORT>/gm/dlzip.aspx',
  'http://<HOST>:<PORT>/'
)
foreach ($u in $urls) {
  try {
    $r = Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 15 -MaximumRedirection 0 -ErrorAction Stop
    $rows.Add("  $u -> $([int]$r.StatusCode)  $($r.RawContentLength) B")
  } catch {
    if ($_.Exception.Response) {
      $code = [int]$_.Exception.Response.StatusCode
      $rows.Add("  $u -> $code")
      if ($code -ge 500) { Chk $false "$u 返回 $code" }
    } else { $rows.Add("  $u -> ERR $($_.Exception.Message.Split([char]10)[0])"); Chk $false "$u 连接失败" }
  }
}
$rows.Add('')

$rows.Add('---- F. 审计日志（只读）----')
$log = Join-Path $sec '_gm_auth.log'
if (Test-Path $log) {
  $li = Get-Item -LiteralPath $log
  $lines = [IO.File]::ReadAllLines($log)
  $rows.Add("  行数=$($lines.Count)  大小=$($li.Length) B  mtime=$($li.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))")
  $rows.Add('  末尾 4 行（原样，含 ip= 字段）：')
  $lines | Select-Object -Last 4 | ForEach-Object { $rows.Add('    ' + $_) }
  $bad = ($lines | Where-Object { $_ -match '(?i)pass(word)?\s*[=:]|pw=|cookie\s*[=:]|token\s*[=:]' }).Count
  Chk ($bad -eq 0) "日志中口令/Cookie/Token 形状行数 = $bad"
}
$rows.Add('')

$rows.Add('---- G. 离线单元测试复跑（候选包自带 guardtest，零生产影响）----')
$gt = '<DEPLOY-ROOT>\G22-379\work\_cc\guardtest.exe'
if (Test-Path -LiteralPath $gt) {
  $o = & $gt 2>&1 | Out-String
  $rows.Add(($o.Trim() -split "`r?`n" | ForEach-Object { '    ' + $_ }) -join "`r`n")
  Chk ($o -match 'ALL PASS|PASS') 'guardtest 输出含 PASS'
} else { Note "未找到 $gt" }
$rows.Add('')

$rows.Add('---- H. 服务状态 ----')
$rows.Add('  W3SVC=' + (Get-Service W3SVC).Status + '  WAS=' + (Get-Service WAS).Status)
$rows.Add('')
$rows.Add("SUMMARY FAIL=$fail")
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $Ev ("05-post-deploy-verify_$stamp.txt")) -Encoding utf8
$txt
exit $(if ($fail -gt 0) { 1 } else { 0 })
