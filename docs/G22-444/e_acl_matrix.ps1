#Requires -Version 7.0
# G22-444 P0-1：ACL 权限矩阵（5 场景 × 10 动作）
# 目的：把「DENY 掩码 / 继承标志 / 允许的操作」三者钉死，避免用错 ACE 得出错误结论。
# 生产等价掩码 = 0x10040（DELETE | FILE_DELETE_CHILD）；icacls 简写 (D,DC) 会多带 SYNCHRONIZE(0x100000)，属伪影。
param([string]$Sand = 'D:\G22_CENTER\07_Deploy\G22-444\sandbox\acl4', [string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-444\evidence')
$ErrorActionPreference = 'Continue'
$utf8 = New-Object Text.UTF8Encoding($false)
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }
if (Test-Path -LiteralPath $Sand) { Remove-Item -LiteralPath $Sand -Recurse -Force }
New-Item -ItemType Directory -Path $Sand -Force | Out-Null
$me = "$env:USERDOMAIN\$env:USERNAME"
$sid = (New-Object Security.Principal.NTAccount($me)).Translate([Security.Principal.SecurityIdentifier]).Value
$MASK_DC = 0x10040
$MASK_D  = 0x10000
$MASK_DCONLY = 0x40

function HashOf([string]$p) { try { if (Test-Path -LiteralPath $p) { return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash } } catch { } return '' }
function ErrOf($e) { $x = $e.Exception; while ($x.InnerException) { $x = $x.InnerException }; return "$($x.GetType().Name): $($x.Message)" }

function AddDenySddl([string]$path, [int]$mask, [string]$aceFlags) {
  $acl = Get-Acl -LiteralPath $path
  $s = $acl.GetSecurityDescriptorSddlForm('All')
  $i = $s.IndexOf('D:'); $j = $s.IndexOf('S:', $i); if ($j -lt 0) { $j = $s.Length }
  $pre = $s.Substring(0, $i); $dacl = $s.Substring($i + 2, $j - $i - 2); $post = $s.Substring($j)
  $ctl = ''
  while ($dacl -match '^(AI|PA|P)') { $ctl += $Matches[1]; $dacl = $dacl.Substring($Matches[1].Length) }
  $ace = '(D;' + $aceFlags + ';0x' + $mask.ToString('X') + ';;;' + $sid + ')'
  $fs = New-Object Security.AccessControl.FileSecurity
  $fs.SetSecurityDescriptorSddlForm($pre + 'D:' + $ctl + $ace + $dacl + $post)
  Set-Acl -LiteralPath $path -AclObject $fs
}
function ClearDeny([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { return }
  $acl = Get-Acl -LiteralPath $path
  $changed = $false
  foreach ($r in @($acl.Access | Where-Object { $_.AccessControlType -eq 'Deny' })) { [void]$acl.RemoveAccessRule($r); $changed = $true }
  if ($changed) { try { Set-Acl -LiteralPath $path -AclObject $acl } catch {} }
}
function DenyMaskOf([string]$path) {
  try { $a = Get-Acl -LiteralPath $path } catch { return -1 }
  $m = 0
  foreach ($x in @($a.Access | Where-Object { $_.AccessControlType -eq 'Deny' })) { $m = $m -bor [int]$x.FileSystemRights }
  return $m
}

$scenarios = @(
  @{ Key='S0'; Desc='基线：不设 DENY'; Mode='none' }
  @{ Key='S1'; Desc='生产现状：目录 DENY(0x10040) + OI/CI 继承'; Mode='dir-inherit' }
  @{ Key='S2'; Desc='仅目录 DENY(0x40=DC)，不继承'; Mode='dir-dc' }
  @{ Key='S3'; Desc='仅文件 DENY(0x10000=D)'; Mode='file-d' }
  @{ Key='S4'; Desc='目录 DENY(DC) + 文件 DENY(D)'; Mode='combo' }
)

$rows = @()
foreach ($s in $scenarios) {
  $dir = Join-Path $Sand $s.Key
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  $dst = Join-Path $dir 'target.md'
  [IO.File]::WriteAllText($dst, ('ORIGINAL-' + ('X' * 200)), $utf8)
  $origHash = HashOf $dst
  $origBytes = [IO.File]::ReadAllBytes($dst)

  switch ($s.Mode) {
    'dir-inherit' { AddDenySddl $dir $MASK_DC 'OICI'; if ((DenyMaskOf $dst) -eq 0) { AddDenySddl $dst $MASK_DC '' } }
    'dir-dc'      { AddDenySddl $dir $MASK_DCONLY '' }
    'file-d'      { AddDenySddl $dst $MASK_D '' }
    'combo'       { AddDenySddl $dir $MASK_DCONLY ''; AddDenySddl $dst $MASK_D '' }
  }
  $dirMask = DenyMaskOf $dir
  $fileMask = DenyMaskOf $dst
  $expDir = switch ($s.Mode) { 'dir-inherit' { $MASK_DC } 'dir-dc' { $MASK_DCONLY } 'combo' { $MASK_DCONLY } default { 0 } }
  $expFile = switch ($s.Mode) { 'dir-inherit' { $MASK_DC } 'file-d' { $MASK_D } 'combo' { $MASK_D } default { 0 } }
  $valid = (($dirMask -eq $expDir) -and ($fileMask -eq $expFile))

  $r = [ordered]@{ Key=$s.Key; Desc=$s.Desc; DirMask=('0x{0:X}' -f $dirMask); FileMask=('0x{0:X}' -f $fileMask); ScenarioValid=$valid; OrigHash=$origHash }

  try { [IO.File]::WriteAllText((Join-Path $dir 'newfile.probe'), 'probe', $utf8); $r.A1_CreateNew = 'OK' } catch { $r.A1_CreateNew = "FAIL($(ErrOf $_))" }
  try { $null = [IO.File]::ReadAllBytes($dst); $r.A2_Read = 'OK' } catch { $r.A2_Read = "FAIL($(ErrOf $_))" }
  try { [IO.File]::WriteAllText($dst, 'INPLACE-SHORT', $utf8); $r.A3_InplaceWrite = 'OK' } catch { $r.A3_InplaceWrite = "FAIL($(ErrOf $_))" }
  try { $r.A3_Bytes = (Get-Item -LiteralPath $dst).Length } catch { $r.A3_Bytes = '?' }
  $r.A3_Changed = ((HashOf $dst) -ne $origHash)
  try { [IO.File]::AppendAllText($dst, "`nAPPEND", $utf8); $r.A4_Append = 'OK' } catch { $r.A4_Append = "FAIL($(ErrOf $_))" }
  try { [IO.File]::WriteAllBytes($dst, $origBytes) } catch {}

  $t5 = Join-Path $dir 'm1.tmp'; [IO.File]::WriteAllText($t5, 'MOVED-CONTENT', $utf8)
  try { Move-Item -LiteralPath $t5 -Destination $dst -Force -ErrorAction Stop; $r.A5_MoveForce = 'OK' } catch { $r.A5_MoveForce = "FAIL($(ErrOf $_))" }
  $r.A5_TargetStillOriginal = ((HashOf $dst) -eq $origHash)
  try { if (Test-Path -LiteralPath $t5) { [IO.File]::Delete($t5); $r.A5_TmpClean = 'OK' } else { $r.A5_TmpClean = '(consumed)' } } catch { $r.A5_TmpClean = "FAIL($(ErrOf $_))" }
  if (Test-Path -LiteralPath $dst) { try { [IO.File]::WriteAllBytes($dst, $origBytes) } catch {} }

  $t6 = Join-Path $dir 'm2.tmp'; $bk = Join-Path $dir 'm2.bak'
  [IO.File]::WriteAllText($t6, 'REPLACED-CONTENT', $utf8)
  try { [IO.File]::Replace($t6, $dst, $bk, $true); $r.A6_FileReplace = 'OK' } catch { $r.A6_FileReplace = "FAIL($(ErrOf $_))" }
  $r.A6_TargetStillOriginal = ((HashOf $dst) -eq $origHash)
  try { if (Test-Path -LiteralPath $t6) { [IO.File]::Delete($t6); $r.A6_TmpClean = 'OK' } else { $r.A6_TmpClean = '(consumed)' } } catch { $r.A6_TmpClean = "FAIL($(ErrOf $_))" }
  if (Test-Path -LiteralPath $bk) { try { [IO.File]::Delete($bk) } catch {} }
  if (Test-Path -LiteralPath $dst) { try { [IO.File]::WriteAllBytes($dst, $origBytes) } catch {} }

  $pr = Join-Path $dir 'del-probe.md'; [IO.File]::WriteAllText($pr, 'X', $utf8)
  try { Remove-Item -LiteralPath $pr -Force -ErrorAction Stop; $r.A7_DeleteFile = 'OK' } catch { $r.A7_DeleteFile = "FAIL($(ErrOf $_))" }
  $sub = Join-Path $dir 'subdir'; New-Item -ItemType Directory -Path $sub -Force | Out-Null
  try { Remove-Item -LiteralPath $sub -Force -Recurse -ErrorAction Stop; $r.A8_DeleteDir = 'OK' } catch { $r.A8_DeleteDir = "FAIL($(ErrOf $_))" }

  $gen = Join-Path $dir 'target.g0001.mdnew'
  try {
    $fs = [IO.File]::Create($gen); $b = [Text.Encoding]::UTF8.GetBytes('GEN-CONTENT'); $fs.Write($b, 0, $b.Length); $fs.Flush($true); $fs.Dispose()
    $h1 = (Get-FileHash -LiteralPath $gen -Algorithm SHA256).Hash
    $r.A9_GenPublish = if ($h1) { 'OK' } else { 'FAIL(no-file)' }
  } catch { $r.A9_GenPublish = "FAIL($(ErrOf $_))" }
  $okf = Join-Path $dir 'target.g0001.ok'
  try { [IO.File]::WriteAllBytes($okf, @()); $r.A10_Marker = if (Test-Path -LiteralPath $okf) { 'OK' } else { 'FAIL(no-file)' } } catch { $r.A10_Marker = "FAIL($(ErrOf $_))" }

  ClearDeny $dir; ClearDeny $dst; ClearDeny $gen; ClearDeny $okf; ClearDeny $pr
  $rows += [pscustomobject]$r
}

$csv = Join-Path $OutDir 'p0_acl_matrix.csv'
[IO.File]::WriteAllText($csv, (($rows | ConvertTo-Csv -NoTypeInformation) -join "`n"), $utf8)
$rows | Format-Table Key,DirMask,FileMask,ScenarioValid,A1_CreateNew,A2_Read,A3_InplaceWrite,A3_Bytes,A4_Append,A5_MoveForce,A5_TargetStillOriginal,A6_FileReplace,A6_TargetStillOriginal,A7_DeleteFile,A8_DeleteDir,A9_GenPublish,A10_Marker,A11_DeleteTarget,A11_TargetGone -AutoSize | Out-String -Width 400
"CSV: $csv"