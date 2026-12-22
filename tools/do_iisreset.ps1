$out='D:\g22\_logs\iisreset.txt'
& "$env:windir\system32\iisreset.exe" /restart *> $out
"exit=$LASTEXITCODE" | Out-File $out -Append -Encoding UTF8
