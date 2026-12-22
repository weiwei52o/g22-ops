$ErrorActionPreference='Stop'
$f='D:\MabinogiPotato\data\db\layout2\newcharacter\renewal\newcharacter2renewal.xml'
$t=[IO.File]::ReadAllText($f,[Text.Encoding]::Unicode)
$reps=@(
 @('name="PreviewTitle" title="_LT[xml.layout.1440]" x="276" y="474" width="56" height="18"','name="PreviewTitle" title="_LT[xml.layout.1440]" x="1000" y="1000" width="1" height="1"'),
 @('name="PreviewFrame" x="276" y="498" width="56" height="84"','name="PreviewFrame" x="1000" y="1000" width="1" height="1"'),
 @('<CheckBox name="PreviewButton1" title="_LT[xml.layout.1441]" x="0" y="0" width="56" height="22" />','<CheckBox name="PreviewButton1" title="_LT[xml.layout.1441]" x="0" y="0" width="1" height="1" />'),
 @('<CheckBox name="PreviewButton2" title="_LT[xml.layout.1442]" x="0" y="28" width="56" height="22" />','<CheckBox name="PreviewButton2" title="_LT[xml.layout.1442]" x="0" y="0" width="1" height="1" />'),
 @('<CheckBox name="PreviewButton3" title="_LT[xml.layout.1443]" x="0" y="56" width="56" height="22" />','<CheckBox name="PreviewButton3" title="_LT[xml.layout.1443]" x="0" y="0" width="1" height="1" />')
)
foreach($r in $reps){
  $n=([regex]::Matches($t,[regex]::Escape($r[0])).Count)
  Write-Output ("  替换 {0} 处: {1}" -f $n,$r[0].Substring(0,[math]::Min(40,$r[0].Length)))
  if($n -lt 1){ throw '未匹配到目标片段，终止' }
  $t=$t.Replace($r[0],$r[1])
}
$enc=New-Object System.Text.UnicodeEncoding($false,$true)
[IO.File]::WriteAllText($f,$t,$enc)
Write-Output ('新文件: ' + (Get-Item -LiteralPath $f).Length + 'B')
Write-Output ('新 SHA256: ' + (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower())
Write-Output '--- 改后控件 ---'
[regex]::Matches($t,'<(Text|Frame|CheckBox)[^>]*(PreviewTitle|PreviewFrame|PreviewButton)[^>]*>') | ForEach-Object { Write-Output ('  ' + $_.Value.Substring(0,[math]::Min(200,$_.Value.Length))) }
