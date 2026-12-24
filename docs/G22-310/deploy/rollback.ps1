$ErrorActionPreference='Stop'
$root='D:\G22_CENTER'
$dst=Join-Path $root '05_Tools\Scripts\_tools\g22_deepcheck.ps1'
$bk=Join-Path $root '_backups\20261224_G22-310\g22_deepcheck.ps1.bak'
if(Test-Path -LiteralPath $bk){ Copy-Item -LiteralPath $bk -Destination $dst -Force; 'ROLLBACK OK 已恢复旧版 ' + (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash.ToUpper() }
else { if(Test-Path -LiteralPath $dst){ Remove-Item -LiteralPath $dst -Force; 'ROLLBACK OK 已删除本轮新增工具（原本不存在）' } else { 'ROLLBACK NOOP 无文件可回滚' } }
