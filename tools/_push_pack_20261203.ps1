$ErrorActionPreference='Stop'
$upd='D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack'
$master='D:\MabinogiPotato\package\470_SQ.pack'
$dir='D:\g22\_newshop\server\wwwroot\web\Launcher'
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'

# 1) 备份线上原包（427MB）
if(-not (Test-Path -LiteralPath "$upd.orig_$stamp")){
  Copy-Item -LiteralPath $upd -Destination "$upd.orig_$stamp" -Force
  Write-Output ('已备份线上原包 -> ' + "$upd.orig_$stamp")
}

# 2) 用母本（已打补丁）替换线上包
Copy-Item -LiteralPath $master -Destination $upd -Force
$ui=Get-Item -LiteralPath $upd
$sha=(Get-FileHash -LiteralPath $upd -Algorithm SHA256).Hash.ToLower()
Write-Output ('线上包: ' + $ui.Length + 'B  sha=' + $sha)

# 3) 改清单行
Copy-Item -LiteralPath "$dir\files.txt" -Destination "$dir\files.txt.bak_pushpack_$stamp" -Force
Copy-Item -LiteralPath "$dir\files.txt.sig" -Destination "$dir\files.txt.sig.bak_pushpack_$stamp" -Force
Copy-Item -LiteralPath "$dir\version.txt" -Destination "$dir\version.txt.bak_pushpack_$stamp" -Force

$lines = Get-Content -LiteralPath "$dir\files.txt"
$new = $lines | ForEach-Object {
  if($_ -match '^package/470_SQ\.pack\|'){
    "package/470_SQ.pack|$($ui.Length)|$sha"
  } else { $_ }
}
if(($new | Where-Object { $_ -match '^package/470_SQ\.pack\|' }).Count -ne 1){ throw '清单里 470_SQ 行数量不对，停止' }
Set-Content -LiteralPath "$dir\files.txt" -Value $new -Encoding UTF8
Set-Content -LiteralPath "$dir\version.txt" -Value '1.2.88' -Encoding UTF8 -NoNewline

# 4) 重签
& (Get-Command pwsh).Source -NoProfile -File 'D:\g22\_tools\launcher_signing\签名更新清单.ps1' -Manifest "$dir\files.txt" -Version '1.2.88' -Write

# 5) 复核
Write-Output ('files.txt ' + (Get-Item -LiteralPath "$dir\files.txt").Length + 'B 行数=' + (Get-Content -LiteralPath "$dir\files.txt").Count)
Get-Content -LiteralPath "$dir\files.txt" | Where-Object { $_ -match '^package/470_SQ\.pack\|' } | ForEach-Object { Write-Output ('  新行: ' + $_) }
Write-Output ('版本: ' + (Get-Content -LiteralPath "$dir\version.txt"))
