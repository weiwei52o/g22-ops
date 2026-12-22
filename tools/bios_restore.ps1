$bk = Get-Content 'D:\g22\_tools\bios_backup.json' -Raw | ConvertFrom-Json
$src = 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS'
foreach($p in $bk.PSObject.Properties){
  if($p.Value){ Set-ItemProperty -Path $src -Name $p.Name -Value $p.Value -ErrorAction SilentlyContinue }
}
'RESTORED' | Set-Content 'D:\g22\_tools\bios_restore.txt'
