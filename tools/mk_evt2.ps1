$log = 'D:\g22\_tools\evt_log.txt'
"whoami: $(whoami)" | Set-Content $log
([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) | Add-Content $log
foreach($s in @('GameServer','Coordinator','LoginServer','MabiEventLog','Acution')){
  reg add "HKLM\SYSTEM\CurrentControlSet\Services\EventLog\Application\$s" /v EventMessageFile /t REG_EXPAND_SZ /d "%SystemRoot%\System32\EventCreate.exe" /f *>> $log
  reg add "HKLM\SYSTEM\CurrentControlSet\Services\EventLog\Application\$s" /v TypesSupported /t REG_DWORD /d 7 /f *>> $log
  reg add "HKLM\SYSTEM\CurrentControlSet\Services\EventLog\Application\$s" /v CustomSD /t REG_SZ /d "O:BAG:SYD:(A;;0x7;;;SY)(A;;0x7;;;BA)(A;;0x2;;;AU)" /f *>> $log
}
"DONE" | Add-Content $log
