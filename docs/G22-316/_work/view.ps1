param([string]$Path,[int]$From=1,[int]$To=400,[string]$Grep='')
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
$b=[IO.File]::ReadAllBytes($Path)
if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){$s=[Text.Encoding]::Unicode.GetString($b,2,$b.Length-2);$e='UTF16LE'}
elseif($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF){$s=[Text.Encoding]::UTF8.GetString($b,3,$b.Length-3);$e='UTF8BOM'}
else{try{$s=(New-Object System.Text.UTF8Encoding($false,$true)).GetString($b);$e='UTF8'}catch{$s=[Text.Encoding]::GetEncoding(949).GetString($b);$e='CP949'}}
$lines=$s -split "`n"
Write-Host ("FILE: $Path  编码: $e  总行: $($lines.Count)")
if($Grep -ne ''){
  for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match $Grep){ "{0,6}: {1}" -f ($i+1), $lines[$i].TrimEnd() } }
  exit 0
}
if($To -gt $lines.Count){$To=$lines.Count}
for($i=$From-1;$i -lt $To;$i++){ "{0,6}: {1}" -f ($i+1), $lines[$i].TrimEnd() }
