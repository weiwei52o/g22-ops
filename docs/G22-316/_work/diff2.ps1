param([string]$A,[string]$B)
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
function ReadText([string]$p){$b=[IO.File]::ReadAllBytes($p)
 if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){return [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2)}
 if($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB){return [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)}
 return [Text.Encoding]::UTF8.GetString($b)}
$x=(ReadText $A) -split "`n" | ForEach-Object { $_.TrimEnd("`r") }
$y=(ReadText $B) -split "`n" | ForEach-Object { $_.TrimEnd("`r") }
$max=[Math]::Max($x.Count,$y.Count)
for($i=0;$i -lt $max;$i++){
  $lx=if($i -lt $x.Count){$x[$i]}else{'<EOF>'}; $ly=if($i -lt $y.Count){$y[$i]}else{'<EOF>'}
  if($lx -ne $ly){ "{0,5} A| {1}`n      B| {2}" -f ($i+1), $lx.Trim(), $ly.Trim() }
}