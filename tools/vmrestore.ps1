$k='HKLM:\HARDWARE\DESCRIPTION\System\BIOS'
Set-ItemProperty $k -Name 'SystemManufacturer' -Value 'QEMU'
Set-ItemProperty $k -Name 'SystemProductName' -Value 'Standard PC (i440FX + PIIX, 1996)'
Set-ItemProperty $k -Name 'SystemFamily' -Value 'To be filled by O.E.M.'
Set-ItemProperty $k -Name 'BIOSVendor' -Value 'SeaBIOS'
Set-ItemProperty $k -Name 'BIOSVersion' -Value '1.16.2-debian-1.16.2-1'
Get-Process 'GameServer(x64)' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
