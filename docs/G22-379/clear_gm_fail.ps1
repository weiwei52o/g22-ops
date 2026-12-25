# G22-379 管理员恢复工具 clear_gm_fail.ps1
# 用途：GM 账号被锁 / 状态文件损坏（fail-closed）时人工解锁。默认只列不改。
# 必须管理员会话运行（密钥目录对普通会话不可见）。改动前自动备份 state.tsv。
param(
  [switch]$List,
  [string]$ClearIp,
  [switch]$ResetAll,
  [switch]$Commit,
  [string]$SecretDir = '<JUNCTION-SERVER>\server_gmsecret'
)
$ErrorActionPreference = 'Stop'
$isAdmin = (New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Output '需要管理员会话（IsAdmin=False）；本工具不改任何文件，直接退出'; exit 3 }
$stDir = Join-Path $SecretDir '_gmfail'
$stFile = Join-Path $stDir 'state.tsv'
Write-Output "状态文件: $stFile"
if (-not (Test-Path -LiteralPath $stFile)) { Write-Output '状态文件不存在（等价于空状态：没有任何 IP 被锁）'; exit 0 }

$raw = [IO.File]::ReadAllText($stFile, (New-Object Text.UTF8Encoding($false)))
$lines = ($raw.Replace("`r","") -split "`n") | Where-Object { $_.Length -gt 0 }
$bad = 0
Write-Output "---- 当前记录（$($lines.Count) 行） ----"
foreach ($ln in $lines) {
  $f = $ln.Split("`t")
  if ($f.Length -ne 4) { Write-Output ("  !! 损坏行: " + $ln); $bad++; continue }
  $until = 0L; [void][long]::TryParse($f[3], [ref]$until)
  $left = if ($until -gt 0) { [TimeSpan]::FromTicks($until - [DateTime]::UtcNow.Ticks).TotalMinutes } else { 0 }
  $state = if ($until -gt [DateTime]::UtcNow.Ticks) { ("已锁定，剩 {0:N1} 分钟" -f $left) } else { '未锁定' }
  Write-Output ("  {0,-16} 失败计数={1,-3} 锁定级别={2,-3} {3}" -f $f[0], $f[1], $f[2], $state)
}
if ($bad -gt 0) { Write-Output "结论：文件有 $bad 行损坏 —— 三页当前对非本机 IP 为 fail-closed（拒绝登录）。用 -ResetAll -Commit 重建空状态即可恢复。" }

if ($ClearIp -or $ResetAll) {
  if (-not $Commit) { Write-Output 'DRY-RUN：未修改。确认无误后加 -Commit 执行。'; exit 0 }
  $bak = Join-Path $stDir ("state.tsv.bak_" + (Get-Date -Format 'yyyyMMdd_HHmmss'))
  Copy-Item -LiteralPath $stFile -Destination $bak -Force
  Write-Output "已备份: $bak"
  if ($ResetAll) {
    [IO.File]::WriteAllText($stFile, '', (New-Object Text.UTF8Encoding($false)))
    Write-Output '已清空全部锁定记录（state.tsv 置空，ACL 由 apply_379 预建，保持不变）'
  } else {
    $keep = $lines | Where-Object { ($_.Split("`t")[0]) -ne $ClearIp }
    [IO.File]::WriteAllText($stFile, (($keep -join "`n") + $(if ($keep.Count -gt 0) { "`n" } else { "" })), (New-Object Text.UTF8Encoding($false)))
    Write-Output "已移除 $ClearIp 的记录（保留 $($keep.Count) 行）"
  }
  Write-Output ('写后大小: ' + (Get-Item -LiteralPath $stFile).Length + ' B')
  exit 0
}
if (-not $List) { Write-Output '提示：-List 只看；-ClearIp <ip> -Commit 解单个；-ResetAll -Commit 全清。' }
exit 0
