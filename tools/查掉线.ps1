param(
  [int]$Minutes = 30,
  [string]$Account = ""
)
# 查玩家掉线：读 Windows 事件日志里的 MabiEventLog（服务端 [LOG] SOURCE = MabiEventLog）
# 用法：
#   pwsh -NoProfile -File 查掉线.ps1                 # 最近 30 分钟所有登录/登出/断开
#   pwsh -NoProfile -File 查掉线.ps1 -Minutes 120 -Account 888888

$ErrorActionPreference = 'Stop'
$t0 = (Get-Date).AddMinutes(-$Minutes)
$ev = Get-WinEvent -FilterHashtable @{LogName='Application'; ProviderName='MabiEventLog'; StartTime=$t0} -MaxEvents 30000 -ErrorAction SilentlyContinue
if (-not $ev) { Write-Host "最近 $Minutes 分钟没有 MabiEventLog 记录"; exit 0 }

$rows = @()
foreach ($e in ($ev | Sort-Object TimeCreated)) {
  $msg = ($e.Message -replace "`r`n", " ")
  if ($msg -match 'disconnected by error|leaved game|entered game|closed by ') {
    if ($Account -and ($msg -notmatch [regex]::Escape($Account))) { continue }
    $code = ''
    if ($msg -match 'disconnected by error \((\d+)\)') { $code = "ERR($($matches[1]))" }
    elseif ($msg -match 'entered game') { $code = 'LOGIN' }
    elseif ($msg -match 'leaved game') { $code = 'LEAVE' }
    $rows += [pscustomobject]@{
      时间 = $e.TimeCreated.ToString('HH:mm:ss')
      事件 = $code
      内容 = $msg.Substring(0, [Math]::Min(150, $msg.Length))
    }
  }
}

if ($rows.Count -eq 0) { Write-Host "最近 $Minutes 分钟没有登录/登出/断开事件"; exit 0 }
$rows | Format-Table -AutoSize -Wrap

$errs = @($rows | Where-Object { $_.事件 -like 'ERR*' })
""
Write-Host ("断开事件 " + $errs.Count + " 条；其中 error(64) " + @($errs | Where-Object { $_.事件 -eq 'ERR(64)' }).Count + " 条（64=客户端异常中断）") -ForegroundColor Yellow
