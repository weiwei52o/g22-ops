# G22-373 rollback_v3.ps1 —— v3 回退（把 3 个页面恢复到 apply_v3 -Commit 之前的 v2 现场）
# 纪律：
#   - 只回退 apply_v3 备份过的 3 个文件；不恢复任何「含旧口令」的历史版本
#   - 不动密钥目录 / ACL / web.config / Launcher / updates / 数据库 / 服务
# 用法：
#   pwsh -NoProfile -File rollback_v3.ps1                 # 列出可用备份与计划（零写入）
#   pwsh -NoProfile -File rollback_v3.ps1 -Restore <stamp>  # 指定快照恢复（须授权）
param([string]$Restore)
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-373'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$log = New-Object System.Collections.Generic.List[string]
function Say($s) { $log.Add($s); Write-Host $s }
$snaps = Get-ChildItem -LiteralPath (Join-Path $Root 'rollback') -Directory -ErrorAction SilentlyContinue |
         Where-Object { $_.Name -like 'v2_*' } | Sort-Object Name -Descending

Say ("G22-373 rollback_v3.ps1  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
Say ("可用快照: " + $(if($snaps){ ($snaps.Name -join ', ') } else { '(无)' }))
if (-not $Restore) {
  foreach ($s in $snaps) {
    Say ("  快照 " + $s.Name + " → " + (Join-Path $s.FullName 'gm'))
    Get-ChildItem -LiteralPath (Join-Path $s.FullName 'gm') -File | ForEach-Object { Say ("    {0,-18} {1,7} B {2}" -f $_.Name, $_.Length, (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash) }
  }
  Say "DRY-RUN：零写入。恢复需 -Restore <stamp> 且获授权。"
  exit 0
}
$dir = Get-ChildItem -LiteralPath (Join-Path $Root 'rollback') -Directory |
       Where-Object { $_.Name -eq ('v2_' + $Restore) } | Select-Object -First 1
if (-not $dir) { Say "找不到快照 v2_$Restore → 中止"; exit 2 }
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Say "恢复需要管理员会话 → 中止"; exit 4 }
$bad = 0
foreach ($f in 'default.aspx','dl.aspx','dlzip.aspx') {
  $src = Join-Path (Join-Path $dir.FullName 'gm') $f
  if (-not (Test-Path -LiteralPath $src)) { Say "快照缺 $f → 中止"; exit 2 }
  Copy-Item -LiteralPath $src -Destination (Join-Path $Prod $f) -Force
  $h = (Get-FileHash -LiteralPath (Join-Path $Prod $f) -Algorithm SHA256).Hash
  $hs = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
  Say ("{0,-16} 恢复后={1} {2}" -f $f, $h.Substring(0,16), $(if($h -eq $hs){'= 快照'}else{'≠ 快照!'}))
  if ($h -ne $hs) { $bad++ }
}
Say ("回退结果：" + $(if($bad -eq 0){'PASS（3 件已回到 v2 现场；密钥目录/ACL 未动）'}else{"FAIL $bad 项"}))
$log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ("rollback_v3_" + (Get-Date -Format 'yyyyMMdd_HHmmss') + ".log")) -Encoding UTF8
if ($bad -ne 0) { exit 3 } else { exit 0 }
