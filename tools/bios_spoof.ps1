$keys = 'SystemManufacturer','SystemProductName','SystemVersion','SystemFamily','SystemSKU','BIOSVendor','BIOSVersion','BIOSReleaseDate','BaseBoardManufacturer','BaseBoardProduct','BaseBoardVersion'
$src = 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS'
$bk = @{}
foreach($k in $keys){ $v = (Get-ItemProperty $src -Name $k -ErrorAction SilentlyContinue).$k; $bk[$k]=$v }
$bk | ConvertTo-Json | Set-Content 'D:\g22\_tools\bios_backup.json' -Encoding UTF8
$set = @{
 SystemManufacturer='ASUSTeK COMPUTER INC.'; SystemProductName='System Product Name'; SystemVersion='System Version'
 SystemFamily='To be filled by O.E.M.'; SystemSKU='SKU'; BIOSVendor='American Megatrends Inc.'
 BIOSVersion='3006'; BIOSReleaseDate='03/22/2024'; BaseBoardManufacturer='ASUSTeK COMPUTER INC.'
 BaseBoardProduct='PRIME Z790-P'; BaseBoardVersion='Rev 1.xx'
}
foreach($kv in $set.GetEnumerator()){ Set-ItemProperty -Path $src -Name $kv.Key -Value $kv.Value -ErrorAction SilentlyContinue }
'DONE' | Set-Content 'D:\g22\_tools\bios_done.txt'
