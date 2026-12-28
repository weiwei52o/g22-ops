#Requires -Version 7.0
# G22-444 探针：生产等价 ACL 下逐动作真实失败原因（单场景，逐条打印内层异常）
param([string]$Sand = 'D:\G22_CENTER\07_Deploy\G22-444\sandbox\probe')
$ErrorActionPreference='Continue'
$utf8=New-Object Text.UTF8Encoding($false)
if(Test-Path -LiteralPath $Sand){ icacls $Sand /remove:d "$env:USERDOMAIN\$env:USERNAME" /T 2>&1|Out-Null; Remove-Item -LiteralPath $Sand -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $Sand -Force|Out-Null
$me="$env:USERDOMAIN\$env:USERNAME"
$dst=Join-Path $Sand 'target.md'
[IO.File]::WriteAllText($dst,('ORIG'+('X'*200)),$utf8)
& icacls $Sand /deny "${me}:(OI)(CI)(D,DC)" 2>&1|Out-Null
"ACE: " + (((& icacls $Sand) 2>$null) -join '')
"ACE dir: " + (((& icacls $Sand)|Where-Object{$_ -match 'DENY'}) -join '|')
"ACE file: " + (((& icacls $dst)|Where-Object{$_ -match 'DENY'}) -join '|')

function Try1($label,[scriptblock]$sb){
  try { & $sb; "OK    $label" }
  catch { $x=$_.Exception; while($x.InnerException){$x=$x.InnerException}
    "FAIL  $label :: $($x.GetType().Name) :: $($x.Message)" }
}
$o=[IO.File]::ReadAllBytes($dst)
Try1 'append(AppendAllText)' { [IO.File]::AppendAllText($dst,'+A',$utf8) }
"      bytes=" + (Get-Item -LiteralPath $dst).Length
Try1 'WriteAllText(existing)' { [IO.File]::WriteAllText($dst,('NEW'+('Y'*100)),$utf8) }
"      bytes=" + (Get-Item -LiteralPath $dst).Length
Try1 'FileStream Open+SetLength+Write' {
  $fs=[IO.File]::Open($dst,'Open','ReadWrite','ReadWrite'); $fs.SetLength(0); $b=[Text.Encoding]::UTF8.GetBytes('FS'); $fs.Write($b,0,2); $fs.Flush($true); $fs.Dispose() }
"      bytes=" + (Get-Item -LiteralPath $dst).Length
$gen=Join-Path $Sand 'target.g0001.mdnew'
Try1 'create new gen file + Flush(true)' {
  $fs=[IO.File]::Create($gen); $b=[Text.Encoding]::UTF8.GetBytes('GEN'); $fs.Write($b,0,3); $fs.Flush($true); $fs.Dispose() }
"      gen exists=" + (Test-Path -LiteralPath $gen) + " bytes=" + (if(Test-Path -LiteralPath $gen){(Get-Item -LiteralPath $gen).Length}else{'-'})
Try1 'create new gen via WriteAllText' { [IO.File]::WriteAllText((Join-Path $Sand 'target.g0002.mdnew'),'GEN2',$utf8) }
Try1 'create empty marker' { [IO.File]::WriteAllBytes((Join-Path $Sand 'target.g0001.ok'),@()) }
Try1 'append to marker (2nd time)' { [IO.File]::AppendAllText((Join-Path $Sand 'target.g0001.ok'),"g0001`n",$utf8) }
Try1 'rename gen -> new name (no overwrite)' { [IO.File]::Move($gen,(Join-Path $Sand 'target.g0001.final')) }
Try1 'Move-Item -Force over existing target' { Move-Item -LiteralPath (Join-Path $Sand 'target.g0001.final') -Destination $dst -Force -ErrorAction Stop }
Try1 'delete tmp' { [IO.File]::Delete((Join-Path $Sand 'target.g0002.mdnew')) }
Try1 'delete target' { [IO.File]::Delete($dst) }

"--- 清理 ---"
icacls $Sand /remove:d $me /T 2>&1|Out-Null
Remove-Item -LiteralPath $Sand -Recurse -Force -ErrorAction SilentlyContinue