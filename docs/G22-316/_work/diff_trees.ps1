$ch1='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script'
$hou='D:\G22_CENTER\01_Server\Production\GameServer64_house\data\script'
$a=@{}; Get-ChildItem -LiteralPath $ch1 -Recurse -File -Filter *.mint | ForEach-Object { $a[$_.FullName.Replace($ch1,'').ToLower()]=$_.Length }
$b=@{}; Get-ChildItem -LiteralPath $hou -Recurse -File -Filter *.mint | ForEach-Object { $b[$_.FullName.Replace($hou,'').ToLower()]=$_.Length }
$onlyHou=@($b.Keys | Where-Object { -not $a.ContainsKey($_) } | Sort-Object)
$onlyCh1=@($a.Keys | Where-Object { -not $b.ContainsKey($_) } | Sort-Object)
$diffSize=@($b.Keys | Where-Object { $a.ContainsKey($_) -and $a[$_] -ne $b[$_] } | Sort-Object)
"仅 HOUSE: $($onlyHou.Count)  仅 CH1: $($onlyCh1.Count)  同名异长: $($diffSize.Count)"
'--- 仅 HOUSE 目录分布 ---'
$onlyHou | Group-Object { (($_ -split '\\')[1..2] -join '\') } | Sort-Object Count -Descending | Select-Object -First 12 | ForEach-Object { "{0,-40}{1}" -f $_.Name,$_.Count }
'--- 仅 HOUSE 前 25 例 ---'
$onlyHou | Select-Object -First 25
'--- 仅 CH1 前 10 例 ---'
$onlyCh1 | Select-Object -First 10
'--- 同名异长 前 10 ---'
$diffSize | Select-Object -First 10 | ForEach-Object { "$_  CH1=$($a[$_]) HOUSE=$($b[$_])" }