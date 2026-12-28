#Requires -Version 7.0
# G22-444 P0-1b：DENY(D) 下「删除目标文件」专项（rd 误删语义）
param([string]$Sand='D:\G22_CENTER\07_Deploy\G22-444\sandbox\del',[string]$OutDir='D:\G22_CENTER\07_Deploy\G22-444\evidence')
$ErrorActionPreference='Continue'
$utf8=New-Object Text.UTF8Encoding($false)
if(-not(Test-Path -LiteralPath $OutDir)){New-Item -ItemType Directory -Path $OutDir -Force|Out-Null}
if(Test-Path -LiteralPath $Sand){Remove-Item -LiteralPath $Sand -Recurse -Force}
New-Item -ItemType Directory -Path $Sand -Force|Out-Null
$me="$env:USERDOMAIN\$env:USERNAME"
$sid=(New-Object Security.Principal.NTAccount($me)).Translate([Security.Principal.SecurityIdentifier]).Value
function ErrOf($e){ $x=$e.Exception; while($x.InnerException){$x=$x.InnerException}; "$($x.GetType().Name): $($x.Message)" }
function AddDenySddl([string]$path,[int]$mask,[string]$aceFlags){
  $acl=Get-Acl -LiteralPath $path
  $s=$acl.GetSecurityDescriptorSddlForm('All')
  $i=$s.IndexOf('D:'); $j=$s.IndexOf('S:',$i); if($j -lt 0){$j=$s.Length}
  $pre=$s.Substring(0,$i); $dacl=$s.Substring($i+2,$j-$i-2); $post=$s.Substring($j)
  $ctl=''; while($dacl -match '^(AI|PA|P)'){ $ctl+=$Matches[1]; $dacl=$dacl.Substring($Matches[1].Length) }
  $ace='(D;'+$aceFlags+';0x'+$mask.ToString('X')+';;;'+$sid+')'
  $fs=New-Object Security.AccessControl.FileSecurity
  $fs.SetSecurityDescriptorSddlForm($pre+'D:'+$ctl+$ace+$dacl+$post)
  Set-Acl -LiteralPath $path -AclObject $fs
}
$rows=@()
foreach($case in @('none','D')){
  $dir=Join-Path $Sand $case; New-Item -ItemType Directory -Path $dir -Force|Out-Null
  $f=Join-Path $dir 'target.md'; [IO.File]::WriteAllText($f,'ORIG',(New-Object Text.UTF8Encoding($false)))
  if($case -eq 'D'){ AddDenySddl $f 0x10000 '' }
  $r=[ordered]@{Case=$case; Mask=('0x{0:X}' -f ((Get-Acl $f).Access | Where-Object {$_.AccessControlType -eq 'Deny'} | ForEach-Object {[int]$_.FileSystemRights}))}
  if($r.Mask -eq '0x0'){ $r.Mask='0x0' }
  try{ Remove-Item -LiteralPath $f -Force -ErrorAction Stop; $r.RmItem='OK' }catch{ $r.RmItem="FAIL($(ErrOf $_))" }
  $r.ExistsAfterRm = (Test-Path -LiteralPath $f)
  try{ [IO.File]::Delete($f); $r.IODelete='OK' }catch{ $r.IODelete="FAIL($(ErrOf $_))" }
  $r.ExistsAfterIO = (Test-Path -LiteralPath $f)
  try{ [IO.File]::Move($f,(Join-Path $dir 'moved.md')); $r.RenameAway='OK' }catch{ $r.RenameAway="FAIL($(ErrOf $_))" }
  $rows+=[pscustomobject]$r
}
$csv=Join-Path $OutDir 'p0_acl_delete.csv'
[IO.File]::WriteAllText($csv,(($rows|ConvertTo-Csv -NoTypeInformation) -join "`n"),$utf8)
$rows|Format-Table -AutoSize|Out-String -Width 300
"CSV: $csv"