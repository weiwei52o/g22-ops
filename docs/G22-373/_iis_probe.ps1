$out='D:\G22_CENTER\07_Deploy\G22-373\EVIDENCE\06-iis-bindings.txt'
$l=New-Object System.Collections.Generic.List[string]
$appcmd='C:\Windows\System32\inetsrv\appcmd.exe'
$l.Add('=== appcmd list sites / bindings')
(& $appcmd list sites /text:* 2>&1) | ForEach-Object { $l.Add($_) }
$l.Add('')
$l.Add('=== appcmd list apps')
(& $appcmd list apps /text:* 2>&1) | ForEach-Object { $l.Add($_) }
$l.Add('')
$l.Add('=== appcmd list vdirs (name,physicalPath)')
(& $appcmd list vdirs 2>&1) | ForEach-Object { $l.Add($_) }
$l.Add('')
$l.Add('=== 应用池')
(& $appcmd list apppool /text:name,pipelineMode,state 2>&1) | ForEach-Object { $l.Add($_) }
$l -join "`r`n" | Set-Content -LiteralPath $out -Encoding UTF8