$out='D:\g22\_tools\vmspoof.log'
"=== $(Get-Date -Format 'HH:mm:ss') ===" | Out-File $out -Encoding UTF8
$k='HKLM:\HARDWARE\DESCRIPTION\System\BIOS'
"--- 原始值 ---" | Out-File $out -Append -Encoding UTF8
Get-ItemProperty $k | Select-Object SystemManufacturer,SystemProductName,BIOSVendor,BIOSVersion,SystemFamily | Format-List | Out-File $out -Append -Encoding UTF8
try{
  Set-ItemProperty $k -Name 'SystemManufacturer' -Value 'ASUSTeK COMPUTER INC.' -ErrorAction Stop
  Set-ItemProperty $k -Name 'SystemProductName' -Value 'System Product Name' -ErrorAction Stop
  Set-ItemProperty $k -Name 'SystemFamily' -Value 'To Be Filled By O.E.M.' -ErrorAction Stop
  Set-ItemProperty $k -Name 'BIOSVendor' -Value 'American Megatrends Inc.' -ErrorAction Stop
  Set-ItemProperty $k -Name 'BIOSVersion' -Value '2004' -ErrorAction Stop
  "--- 伪装写入成功 ---" | Out-File $out -Append -Encoding UTF8
}catch{ "写入失败: $($_.Exception.Message)" | Out-File $out -Append -Encoding UTF8 }
Get-ItemProperty $k | Select-Object SystemManufacturer,SystemProductName,BIOSVendor,BIOSVersion,SystemFamily | Format-List | Out-File $out -Append -Encoding UTF8
Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep 3
$g='D:\g22\_newshop\server\GameServer64_ch1'
$pr=Start-Process -FilePath "$g\GameServer(x64).exe" -ArgumentList 'setting:"file://data/features.xml=Regular, China"' -WorkingDirectory $g -PassThru
Start-Sleep 20
$p=Get-Process -Id $pr.Id -ErrorAction SilentlyContinue
if($p){ "伪装后 cpu=$([math]::Round($p.CPU,2))s 线程=$($p.Threads.Count) mem=$([math]::Round($p.WorkingSet64/1MB,0))MB" | Out-File $out -Append -Encoding UTF8 } else { "进程退出" | Out-File $out -Append -Encoding UTF8 }
Get-NetTCPConnection -State Listen -LocalPort 21020 -ErrorAction SilentlyContinue | ForEach-Object { "21020 在听!" | Out-File $out -Append -Encoding UTF8 }
