# G22-290 rollback.ps1 —— 用 backup 原件回滚（恢复到改前的 activeness="true"）
# 人工执行；不启停服务端。校验回滚后 SHA == 清单"改前SHA256"。

param(
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$dep   = Split-Path -Parent $PSScriptRoot
if(-not (Test-Path (Join-Path $dep 'SHA256-改前改后.csv'))){ $dep = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-290' }
$prod  = 'D:\G22_CENTER\01_Server\Production'
$csv   = Join-Path $dep 'SHA256-改前改后.csv'
$bak   = Join-Path $dep 'backup'
$log   = Join-Path $dep ('rollback.log.' + (Get-Date -Format 'yyyyMMdd_HHmmss'))

$rows = Import-Csv -LiteralPath $csv -Encoding UTF8
"清单文件数: $($rows.Count)   DryRun=$DryRun" | Tee-Object -FilePath $log

$proc = Get-Process -Name 'GameServer64*' -ErrorAction SilentlyContinue
if($proc){ "警告：GameServer 进程在运行，回滚后需人工重启才生效。" | Tee-Object -FilePath $log -Append }

$ok = 0; $bad = 0
foreach($r in $rows){
  $dst = Join-Path $prod "$($r.端)\data\db\GameQuest\ShadowMission\$($r.文件)"
  $src = Join-Path $bak  "$($r.端)\$($r.文件)"
  if(-not (Test-Path -LiteralPath $src)){ "缺失备份: $src" | Tee-Object -FilePath $log -Append; $bad++; continue }
  if(-not $DryRun){
    Copy-Item -LiteralPath $src -Destination $dst -Force
    $aft = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    if($aft -ne $r.改前SHA256){ "回滚校验失败: $($r.端)/$($r.文件)" | Tee-Object -FilePath $log -Append; $bad++; continue }
  }
  $ok++
}
"完成：回滚 $ok，异常 $bad（DryRun=$DryRun）" | Tee-Object -FilePath $log -Append
"日志: $log"
if($bad -gt 0){ exit 1 }
