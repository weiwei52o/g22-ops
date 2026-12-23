# G22-293 apply.ps1 —— 把 stage 中的"木桩 2 本面板隐藏版"部署到正式两端
# 人工在维护窗口执行；本脚本不启停服务端。
# 安全规则：
#   1) 逐文件校验当前 SHA == 清单"改前SHA256"，否则跳过并报错（防覆盖他人改动）；
#   2) 若当前 SHA 已 == "改后SHA256"，说明已部署，计入 already 不算失败；
#   3) 覆盖后立即校验 == "改后SHA256"。

param([switch]$DryRun,[string]$ProdRoot = 'D:\G22_CENTER\01_Server\Production')
$ErrorActionPreference = 'Stop'
$dep   = Split-Path -Parent $PSScriptRoot
if(-not (Test-Path (Join-Path $dep 'SHA256-改前改后.csv'))){ $dep = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-293' }
$prod  = $ProdRoot
$csv   = Join-Path $dep 'SHA256-改前改后.csv'
$stage = Join-Path $dep 'stage'
$log   = Join-Path $dep ('apply.log.' + (Get-Date -Format 'yyyyMMdd_HHmmss'))

$rows = Import-Csv -LiteralPath $csv -Encoding UTF8
"清单文件数: $($rows.Count)   DryRun=$DryRun" | Tee-Object -FilePath $log

$proc = Get-Process -Name 'GameServer64*' -ErrorAction SilentlyContinue
if($proc){ "警告：检测到 GameServer 进程在运行（$($proc.ProcessName -join ',')）。建议停服后部署，部署后由人工重启生效。" | Tee-Object -FilePath $log -Append }

$ok = 0; $already = 0; $bad = 0
foreach($r in $rows){
  $dst = Join-Path $prod "$($r.端)\data\db\GameQuest\ShadowMission\$($r.文件)"
  $src = Join-Path $stage "$($r.端)\$($r.文件)"
  if(-not (Test-Path -LiteralPath $dst)){ "缺失目标: $dst" | Tee-Object -FilePath $log -Append; $bad++; continue }
  if(-not (Test-Path -LiteralPath $src)){ "缺失源: $src" | Tee-Object -FilePath $log -Append; $bad++; continue }
  $cur = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
  if($cur -eq $r.改后SHA256){ "已部署（当前=改后SHA），跳过: $($r.端)/$($r.文件)" | Tee-Object -FilePath $log -Append; $already++; continue }
  if($cur -ne $r.改前SHA256){
    "跳过（当前SHA既非改前也非改后，可能已被他人修改）: $($r.端)/$($r.文件) 当前=$cur" | Tee-Object -FilePath $log -Append; $bad++; continue
  }
  if(-not $DryRun){
    Copy-Item -LiteralPath $src -Destination $dst -Force
    $aft = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    if($aft -ne $r.改后SHA256){ "失败（改后SHA不符）: $($r.端)/$($r.文件)" | Tee-Object -FilePath $log -Append; $bad++; continue }
  }
  $ok++
}
"完成：本次修改 $ok，已部署跳过 $already，异常 $bad（DryRun=$DryRun）" | Tee-Object -FilePath $log -Append
"日志: $log"
if($bad -gt 0){ exit 1 }
