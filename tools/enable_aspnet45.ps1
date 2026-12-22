$out = 'D:\g22\_logs\aspnet45_enable.txt'
if (Test-Path $out) { Remove-Item $out -Force }
$dism = "$env:windir\system32\dism.exe"
& $dism /online /enable-feature /featurename:IIS-ASPNET45 /all /norestart *> $out
"exit=$LASTEXITCODE" | Out-File $out -Append -Encoding UTF8
