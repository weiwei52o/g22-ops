$ErrorActionPreference = 'Continue'
$log = 'D:\g22\_logs\defrag_off_20261128.log'
"== start $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==" | Out-File $log -Encoding Default
schtasks /Change /TN "\Microsoft\Windows\Defrag\ScheduledDefrag" /DISABLE 2>&1 | Out-File $log -Append -Encoding Default
"exit=$LASTEXITCODE" | Out-File $log -Append -Encoding Default
schtasks /Query /TN "\Microsoft\Windows\Defrag\ScheduledDefrag" /FO LIST 2>&1 | Out-File $log -Append -Encoding Default
fsutil behavior query DisableDeleteNotify 2>&1 | Out-File $log -Append -Encoding Default
"== done ==" | Out-File $log -Append -Encoding Default
