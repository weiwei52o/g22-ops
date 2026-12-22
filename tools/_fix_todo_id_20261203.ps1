$ErrorActionPreference='Stop'
$enc = New-Object System.Text.UTF8Encoding($true)
# 09 / 02 / 每日日志：只改含“新号建角实机验证”的行
$files = Get-ChildItem -LiteralPath 'D:\G22_PROJECT_MEMORY' -Recurse -File -Include *.md | Where-Object { $_.FullName -notlike '*_backups*' }
foreach($f in $files){
  $txt = [System.IO.File]::ReadAllText($f.FullName, [System.Text.Encoding]::UTF8)
  if($txt.Contains('新号建角实机验证') -and $txt.Contains('TODO-20261203-005')){
    $lines = $txt -split "`n", 0
    $out = New-Object System.Collections.Generic.List[string]
    $changed = 0
    foreach($l in $lines){
      if($l.Contains('新号建角实机验证') -and $l.Contains('TODO-20261203-005')){ $out.Add($l.Replace('TODO-20261203-005','TODO-20261203-010')); $changed++ }
      else { $out.Add($l) }
    }
    if($changed -gt 0){
      $crlf = $txt.Contains("`r`n")
      $sep = if($crlf){"`r`n"}else{"`n"}
      $joined = ($out -join $sep)
      [System.IO.File]::WriteAllText($f.FullName, $joined, $enc)
      Write-Output ("修正 " + $changed + " 行: " + $f.FullName)
    }
  }
}
# events.jsonl 最后一条
$ev = 'D:\G22_PROJECT_MEMORY\_registry\events.jsonl'
$t = [System.IO.File]::ReadAllText($ev, [System.Text.Encoding]::UTF8)
$t2 = $t.Replace('"id":"TODO-20261203-005","type":"todo"','"id":"TODO-20261203-010","type":"todo"')
if($t2 -ne $t){ [System.IO.File]::WriteAllText($ev, $t2, $enc); Write-Output '事件流编号已改为 TODO-20261203-010' } else { Write-Output '事件流未命中' }
