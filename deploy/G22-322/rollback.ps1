# G22-322 rollback：整体回滚（服务端四文件 + 客户端 pack 字节段 / 名称表 / chunks / 清单 / 签名 / verify_cache）
param([string]$Root = 'D:\G22_CENTER')
$ErrorActionPreference = 'Stop'
$dep = "$Root\07_Deploy\G22-322"
$bk  = "$Root\03_Project_Memory\_backups\20261224_G22-322"
$man = Import-Csv "$dep\MANIFEST.csv" -Encoding UTF8

Write-Host '== [1/3] 服务端四文件回填 =='
foreach ($r in $man) {
  if (-not (Test-Path $r.备份路径)) { throw "备份缺失，拒绝回滚：$($r.备份路径)" }
  Copy-Item -LiteralPath $r.备份路径 -Destination $r.部署目标 -Force
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -ne $r.改前SHA256) { throw "回滚后哈希不符：$($r.部署目标)" }
  Write-Host "  OK $($r.服)/$($r.文件)"
}

Write-Host '== [2/3] 客户端回滚 =='
& py "$dep\client_patch.py" rollback
if ($LASTEXITCODE -ne 0) { throw '客户端回滚失败' }

Write-Host '== [3/3] 复核 =='
& py "$dep\client_patch.py" precheck
foreach ($r in $man) {
  if ((Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash -ne $r.改前SHA256) { throw "复核失败：$($r.部署目标)" }
}
Write-Host 'ROLLBACK DONE：四个服务端文件与客户端资源均已回到改前状态'
