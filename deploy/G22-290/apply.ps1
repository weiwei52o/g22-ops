# G22-290 apply.ps1 —— 把 stage 中"面板入口隐藏版"ShadowMission 模板部署到正式两端的 ShadowMission 目录
# 使用前提：人工在维护窗口执行；本脚本不启停服务端。
# 行为：逐文件校验当前 SHA == 清单"改前SHA256"（防覆盖他人改动）→ 覆盖 → 校验 == "改后SHA256"。

param(
  [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
$dep   = Split-Path -Parent $PSScriptRoot
if(-not (Test-Path (Join-Path $dep 'SHA256-改前改后.csv'))){ $dep = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-290' }
$prod  = 'D:\G22_CENTER\01_Server\Production'
$csv   = Join-Path $dep 'SHA256-改前改后.csv'
$stage = Join-Path $dep 'stage'
$log   = Join-Path $dep ('apply.log.' + (Get-Date -Format 'yyyyMMdd_HHmmss'))

$rows = Import-Csv -LiteralPath $csv -Encoding UTF8
"清单文件数: $($rows.Count)   DryRun=$DryRun" | Tee-Object -FilePath $log

$proc = Get-Process -Name 'GameServer64*' -ErrorAction SilentlyContinue
if($proc){ "警告：检测到 GameServer 进程在运行（$($proc.ProcessName -join ',')）。建议停服后部署或部署后由人工重启使改动生效。" | Tee-Object -FilePath $log -Append }

$ok = 0; $bad = 0
foreach($r in $rows){
  $dst = Join-Path $prod "$($r.端)\data\db\GameQuest\ShadowMission\$($r.文件)"
  $src = Join-Path $stage "$($r.端)\$($r.文件)"
  if(-not (Test-Path -LiteralPath $dst)){ "缺失目标: $dst" | Tee-Object -FilePath $log -Append; $bad++; continue }
  if(-not (Test-Path -LiteralPath $src)){ "缺失源: $src" | Tee-Object -FilePath $log -Append; $bad++; continue }
  $cur = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
  if($cur -ne $r.改前SHA256){
    "跳过（当前SHA与清单改前不一致，可能已被他人修改）: $($r.端)/$($r.文件) 当前=$cur" | Tee-Object -FilePath $log -Append; $bad++; continue
  }
  if(-not $DryRun){
    Copy-Item -LiteralPath $src -Destination $dst -Force
    $aft = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    if($aft -ne $r.改后SHA256){ "失败（改后SHA不符）: $($r.端)/$($r.文件)" | Tee-Object -FilePath $log -Append; $bad++; continue }
  }
  $ok++
}
"完成：成功 $ok，异常/跳过 $bad（DryRun=$DryRun）" | Tee-Object -FilePath $log -Append
"日志: $log"
if($bad -gt 0){ exit 1 }
