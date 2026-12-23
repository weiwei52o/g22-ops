# G22-293 rollback.ps1 —— 用 backup 原件回滚木桩 2 本（activeness 恢复 "true"）
# 人工执行；不启停服务端。
# 安全规则（比 G22-290 更严）：
#   1) 只有当前 SHA == 清单"改后SHA256"（即确由本包改出）才回滚；
#   2) 当前已是"改前SHA256"说明无需回滚，跳过；
#   3) 当前是第三种状态（被其他任务改过）→ 拒绝回滚，避免误覆盖他人更新；
#   4) 回滚后校验 == "改前SHA256"。

param([switch]$DryRun,[string]$ProdRoot = 'D:\G22_CENTER\01_Server\Production')
$ErrorActionPreference = 'Stop'
$dep  = Split-Path -Parent $PSScriptRoot
if(-not (Test-Path (Join-Path $dep 'SHA256-改前改后.csv'))){ $dep = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-293' }
$prod = $ProdRoot
$csv  = Join-Path $dep 'SHA256-改前改后.csv'
$bak  = Join-Path $dep 'backup'
$log  = Join-Path $dep ('rollback.log.' + (Get-Date -Format 'yyyyMMdd_HHmmss'))

$rows = Import-Csv -LiteralPath $csv -Encoding UTF8
"清单文件数: $($rows.Count)   DryRun=$DryRun" | Tee-Object -FilePath $log

$proc = Get-Process -Name 'GameServer64*' -ErrorAction SilentlyContinue
if($proc){ "警告：GameServer 进程在运行，回滚后需人工重启才生效。" | Tee-Object -FilePath $log -Append }

$ok = 0; $noNeed = 0; $bad = 0
foreach($r in $rows){
  $dst = Join-Path $prod "$($r.端)\data\db\GameQuest\ShadowMission\$($r.文件)"
  $src = Join-Path $bak  "$($r.端)\$($r.文件)"
  if(-not (Test-Path -LiteralPath $src)){ "缺失备份: $src" | Tee-Object -FilePath $log -Append; $bad++; continue }
  if(-not (Test-Path -LiteralPath $dst)){ "缺失目标: $dst" | Tee-Object -FilePath $log -Append; $bad++; continue }
  $cur = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
  if($cur -eq $r.改前SHA256){ "无需回滚（已是改前态）: $($r.端)/$($r.文件)" | Tee-Object -FilePath $log -Append; $noNeed++; continue }
  if($cur -ne $r.改后SHA256){
    "拒绝回滚（当前SHA为第三种状态，可能被其他任务改过）: $($r.端)/$($r.文件) 当前=$cur" | Tee-Object -FilePath $log -Append; $bad++; continue
  }
  if(-not $DryRun){
    Copy-Item -LiteralPath $src -Destination $dst -Force
    $aft = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    if($aft -ne $r.改前SHA256){ "回滚校验失败: $($r.端)/$($r.文件)" | Tee-Object -FilePath $log -Append; $bad++; continue }
  }
  $ok++
}
"完成：回滚 $ok，无需回滚 $noNeed，异常 $bad（DryRun=$DryRun）" | Tee-Object -FilePath $log -Append
"日志: $log"
if($bad -gt 0){ exit 1 }
