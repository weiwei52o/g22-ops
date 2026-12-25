# G22-379 部署脚本 apply_379.ps1（候选包配套；默认 DRY-RUN，-Commit 才写）
# 做三件事：①备份三个 GM 页 ②建 server_gmsecret\_gmfail 状态目录并收紧 ACL ③落三个候选页
# 需要管理员会话（密钥目录只有 SYSTEM/Administrators/AppPool/IIS_IUSRS 可读）
param(
  [switch]$Commit,
  [string]$TargetRoot = '<SERVER-ROOT>\wwwroot\web\gm',
  [string]$SecretDir  = '<JUNCTION-SERVER>\server_gmsecret',
  [string]$AppPool    = 'DefaultAppPool'
)
$ErrorActionPreference = 'Stop'
$Out  = '<DEPLOY-ROOT>\G22-379'
$REAL = '<SERVER-ROOT>\wwwroot\web\gm'
$Pay  = Join-Path $Out 'payload\gm'
$EvDir= Join-Path $Out 'EVIDENCE'
$Sandbox = ($TargetRoot -ne $REAL)
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok,$msg){ $script:rows.Add(('  ' + $(if($ok){'PASS'}else{'FAIL'}) + '  ' + $msg)); if(-not $ok){ $script:fail++ } }

$jobs = @(
  @{ N='default.aspx'; Base='7895EE5C（前 8 位；完整值仅本地保留）'; Cand='1FB1F854（前 8 位；完整值仅本地保留）' },
  @{ N='dl.aspx';      Base='4F7A2D3D（前 8 位；完整值仅本地保留）'; Cand='6DC589E5（前 8 位；完整值仅本地保留）' },
  @{ N='dlzip.aspx';   Base='589DB609（前 8 位；完整值仅本地保留）'; Cand='081C776F（前 8 位；完整值仅本地保留）' }
)
$mode = if ($Commit) { 'COMMIT' } else { 'DRY-RUN' }
$isAdmin = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$rows.Add("G22-379 apply 模式=$mode 时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  IsAdmin=$isAdmin  目标=$TargetRoot")
$rows.Add("状态目录=$SecretDir\_gmfail  应用池=$AppPool  沙箱=$Sandbox")
$rows.Add('')
$rows.Add('---- 1. 前置检查 ----')
foreach ($j in $jobs) {
  $src = Join-Path $Pay $j.N; $dst = Join-Path $TargetRoot $j.N
  Chk (Test-Path -LiteralPath $src) "候选件存在 $($j.N)"
  Chk (Test-Path -LiteralPath $dst) "目标存在 $($j.N)"
  if ((Test-Path -LiteralPath $src) -and (Test-Path -LiteralPath $dst)) {
    $hc = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
    Chk ($hc -eq $j.Cand) "候选哈希=登记值 $($j.N)"
    $hp = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    if ($hp -eq $j.Cand) { $rows.Add("  NOTE $($j.N) 已是候选件（重复执行）") }
    else { Chk ($hp -eq $j.Base) "目标当前哈希=基线 $($j.N)（实际 $($hp.Substring(0,16))…）" }
  }
}
if (-not $Sandbox) {
  Chk $isAdmin '正式路径 + 密钥目录操作要求管理员会话（IsAdmin=True）'
  $appcmd = Join-Path $env:windir 'system32\inetsrv\appcmd.exe'
  if (Test-Path -LiteralPath $appcmd) {
    # G22-381 回灌（源自 G22-382 验证过的副本）：原写法取站点级 applicationDefaults.applicationPool，
    # 该节点在 IIS 中不存在、恒为空，导致断言必然 FAIL 并阻断部署。改为查站点根应用节点，
    # 并用 applicationHost.config 直读值作第二重印证；站点级空值降级为 INFO 记录。
    $spSite = ("$(& $appcmd list site "mabinogi-web" /text:applicationDefaults.applicationPool 2>&1)").Trim()
    $sp = ("$(& $appcmd list app "mabinogi-web/" /text:applicationPool 2>&1)").Trim()
    $rows.Add("  INFO 站点级 applicationDefaults.applicationPool='" + $spSite + "'（IIS 无此节点，恒为空）")
    Chk ($sp -eq $AppPool) ("站点根应用 mabinogi-web/ 的应用池 = " + $AppPool + "（实际 '" + $sp + "'）")
    $cfgPath = Join-Path $env:windir 'system32\inetsrv\config\applicationHost.config'
    $cfgTxt = [IO.File]::ReadAllText($cfgPath)
    $m = [regex]::Match($cfgTxt, 'name="mabinogi-web"[^>]*>\s*<application path="/" applicationPool="([^"]+)"')
    Chk ($m.Groups[1].Value -eq $AppPool) ("applicationHost.config 站点根 applicationPool = '" + $m.Groups[1].Value + "'")
  } else { $rows.Add('  WARN 未找到 appcmd，应用池核对交由人工完成') }
  Chk (Test-Path -LiteralPath $SecretDir) "密钥目录存在 $SecretDir"
  $sdAcl = & icacls $SecretDir 2>&1 | Out-String
  Chk ($sdAcl -match 'IIS APPPOOL\\DefaultAppPool') '密钥目录 ACL 含 DefaultAppPool（读）'
}
$rows.Add('')
$rows.Add('---- 2. 计划 ----')
$rows.Add("  ① 备份 3 个当前页到 $(Join-Path $Out 'backup')\$stamp\")
if (-not $Sandbox) {
  $rows.Add("  ② 建 $SecretDir\_gmfail\：SYSTEM/Administrators 完全控制、DefaultAppPool 修改、IIS_IUSRS 只读（只给这个子目录写权限，密钥目录本身不加写）")
  $rows.Add("  ③ 预建空 state.tsv（同 ACL，供 File.Replace 保留目标 ACL）")
}
$rows.Add('  ④ 覆盖 3 个候选页并逐字节校验；不启停服务、不回收应用池、不碰 gm.pass / gm.allow.txt / .bak_* / web.config')
if (-not $Commit) {
  $rows.Add('')
  $rows.Add("DRY-RUN 结束：未写入任何文件  FAIL=$fail")
  $txt = $rows -join "`r`n"
  if (-not (Test-Path -LiteralPath $EvDir)) { New-Item -ItemType Directory -Path $EvDir -Force | Out-Null }
  $txt | Set-Content -LiteralPath (Join-Path $EvDir ("04-apply-dryrun_$stamp.txt")) -Encoding utf8
  $txt; exit $(if($fail -gt 0){1}else{0})
}
if ($fail -gt 0) {
  $rows.Add('前置检查 FAIL —— 拒绝写入')
  $txt = $rows -join "`r`n"
  $txt | Set-Content -LiteralPath (Join-Path $EvDir ("04-apply-abort_$stamp.txt")) -Encoding utf8
  $txt; exit 2
}

$bakDir = Join-Path (Join-Path $Out 'backup') $stamp
New-Item -ItemType Directory -Path $bakDir -Force | Out-Null
$rows.Add('')
$rows.Add('---- 3. 备份 ----')
foreach ($j in $jobs) {
  $dst = Join-Path $TargetRoot $j.N
  $bak = Join-Path $bakDir ($j.N + '.BAK')
  Copy-Item -LiteralPath $dst -Destination $bak -Force
  $hb = (Get-FileHash -LiteralPath $bak -Algorithm SHA256).Hash
  Chk ($hb -eq $j.Base) "备份哈希=基线 $($j.N)"
}
if ($fail -gt 0) { $rows.Add('备份 FAIL —— 停止'); $rows -join "`r`n" | Set-Content -LiteralPath (Join-Path $EvDir "04-apply-abort_$stamp.txt") -Encoding utf8; $rows -join "`r`n"; exit 4 }

if (-not $Sandbox) {
  $rows.Add('')
  $rows.Add('---- 4. 状态目录与 ACL ----')
  $stDir = Join-Path $SecretDir '_gmfail'
  if (-not (Test-Path -LiteralPath $stDir)) { New-Item -ItemType Directory -Path $stDir -Force | Out-Null; $rows.Add("  已创建 $stDir") }
  & icacls $stDir /inheritance:r /grant "SYSTEM:(OI)(CI)F" /grant "Administrators:(OI)(CI)F" /grant "IIS APPPOOL\${AppPool}:(OI)(CI)M" /grant "IIS_IUSRS:(OI)(CI)RX" 2>&1 | Out-Null
  Chk ($LASTEXITCODE -eq 0) '状态目录 ACL 设置成功（继承已断开，最小权限）'
  $stFile = Join-Path $stDir 'state.tsv'
  if (-not (Test-Path -LiteralPath $stFile)) { [IO.File]::WriteAllText($stFile, '', (New-Object Text.UTF8Encoding($false))); $rows.Add('  已预建空 state.tsv') }
  & icacls $stFile /inheritance:r /grant "SYSTEM:F" /grant "Administrators:F" /grant "IIS APPPOOL\${AppPool}:M" /grant "IIS_IUSRS:R" 2>&1 | Out-Null
  Chk ($LASTEXITCODE -eq 0) 'state.tsv ACL 设置成功（AppPool 只对这一个文件有修改权）'
  $rows.Add('  实测 ACL:')
  (& icacls $stDir 2>&1) | ForEach-Object { $rows.Add('    ' + $_) }
  (& icacls $stFile 2>&1) | ForEach-Object { $rows.Add('    ' + $_) }
}

$rows.Add('')
$rows.Add('---- 5. 写入三页 ----')
foreach ($j in $jobs) {
  $src = Join-Path $Pay $j.N; $dst = Join-Path $TargetRoot $j.N
  Copy-Item -LiteralPath $src -Destination $dst -Force
  $ha = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
  Chk ($ha -eq $j.Cand) "写后哈希=候选值 $($j.N)"
  $a = [IO.File]::ReadAllBytes($src); $b = [IO.File]::ReadAllBytes($dst)
  $same = ($a.Length -eq $b.Length)
  if ($same) { for ($i=0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { $same = $false; break } } }
  Chk $same "逐字节一致 $($j.N)"
}
$w3 = Get-Service W3SVC -ErrorAction SilentlyContinue
$rows.Add("  服务后置: W3SVC=$($w3.Status)（本脚本未启停/未回收）")
$rows.Add('')
$rows.Add("COMMIT 结束 FAIL=$fail 备份=$bakDir")
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $EvDir ("04-apply-commit_$stamp.txt")) -Encoding utf8
$txt
exit $(if($fail -gt 0){1}else{0})
