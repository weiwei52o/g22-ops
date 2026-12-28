#Requires -Version 7.0
<# G22-444R · 代际文件权限与误删防护矩阵（每项独立副本，产出 evidence/p0_gen_protection.csv） #>
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-444R\sandbox'
$P = Join-Path $Root 'protect'
. 'D:\G22_CENTER\07_Deploy\G22-444R\guard_v3.ps1'
function Add-DenySddl([string]$path, [int]$mask, [string]$aceFlags) {
  $acl = Get-Acl -LiteralPath $path
  $s = $acl.GetSecurityDescriptorSddlForm('All')
  $i = $s.IndexOf('D:'); $j = $s.IndexOf('S:', $i); if ($j -lt 0) { $j = $s.Length }
  $pre = $s.Substring(0, $i); $dacl = $s.Substring($i + 2, $j - $i - 2); $post = $s.Substring($j)
  $ctl = ''
  while ($dacl -match '^(AI|PA|P)') { $ctl += $Matches[1]; $dacl = $dacl.Substring($Matches[1].Length) }
  $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
  $ace = '(D;' + $aceFlags + ';0x' + $mask.ToString('X') + ';;;' + $sid + ')'
  $fs = New-Object Security.AccessControl.FileSecurity
  $fs.SetSecurityDescriptorSddlForm($pre + 'D:' + $ctl + $ace + $dacl + $post)
  Set-Acl -LiteralPath $path -AclObject $fs
}
function Clear-Deny([string]$path) {
  if (-not (Test-Path -LiteralPath $path)) { return }
  $acl = Get-Acl -LiteralPath $path
  foreach ($r in @($acl.Access | Where-Object { $_.AccessControlType -eq 'Deny' })) { [void]$acl.RemoveAccessRule($r) }
  try { Set-Acl -LiteralPath $path -AclObject $acl } catch { }
}
if (Test-Path -LiteralPath $P) { Get-ChildItem -LiteralPath $P -Recurse -File -Force | ForEach-Object { Clear-Deny $_.FullName }; Remove-Item -LiteralPath $P -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $P -Force | Out-Null

$rows = @()
$n = 0
function New-GenFile([string]$tag, [switch]$RO) {
  $script:n++
  $f = Join-Path $P ("g{0}_{1}.new" -f $script:n, $tag)
  [IO.File]::WriteAllText($f, "PAYLOAD-$tag", (New-Object Text.UTF8Encoding($false)))
  if ($RO) { [void](Set-GenReadOnly $f) }
  return $f
}
function T-Del([string]$f) { try { Remove-Item -LiteralPath $f -Force -ErrorAction Stop; return 'OK' } catch { return 'FAIL' } }
function T-IoDel([string]$f) { try { [IO.File]::Delete($f); return 'OK' } catch { return 'FAIL' } }
function T-Over([string]$f) { try { [IO.File]::WriteAllText($f, 'OVERWRITTEN', (New-Object Text.UTF8Encoding($false))); return 'OK' } catch { return 'FAIL' } }
function Add-Row($tag, $protect, $del, $iodel, $over, $note) {
  $script:rows += [pscustomobject]@{ Gen = $tag; Protect = $protect; RemoveItemForce = $del; IoFileDelete = $iodel; Overwrite = $over; Note = $note }
}

Add-Row 'G0-control' 'none' (T-Del (New-GenFile 'c1')) (T-IoDel (New-GenFile 'c2')) (T-Over (New-GenFile 'c3')) '对照组：无保护'
Add-Row 'G1-readonly' 'ReadOnly' (T-Del (New-GenFile 'r1' -RO)) (T-IoDel (New-GenFile 'r2' -RO)) (T-Over (New-GenFile 'r3' -RO)) 'Remove-Item -Force 会先清属性；裸 Delete/覆盖失败'
$f = New-GenFile 'r4' -RO; [void](Clear-GenReadOnly $f)
Add-Row 'G1b-cleared' 'ReadOnly 已显式解除' (T-Del $f) 'n/a' 'n/a' '清理须先解除属性'

$d2 = Join-Path $P 'd2'; New-Item -ItemType Directory -Path $d2 -Force | Out-Null
Add-DenySddl $d2 0x10040 'OICI'
$f2 = Join-Path $d2 'g2.new'; [IO.File]::WriteAllText($f2, 'G2', (New-Object Text.UTF8Encoding($false)))
$inh = [bool]@((Get-Acl -LiteralPath $f2).Access | Where-Object { $_.AccessControlType -eq 'Deny' })
$f2b = Join-Path $d2 'g2b.new'; [IO.File]::WriteAllText($f2b, 'G2B', (New-Object Text.UTF8Encoding($false)))
$f2c = Join-Path $d2 'g2c.new'; [IO.File]::WriteAllText($f2c, 'G2C', (New-Object Text.UTF8Encoding($false)))
Add-Row 'G2-dir-deny' '目录DENY(OI,CI)(D,DC)' (T-Del $f2) (T-IoDel $f2b) (T-Over $f2c) "新建代际继承DENY=$inh（False=目录DENY不保护代际）"
Clear-Deny $d2

$f3 = New-GenFile 'f3'; Add-DenySddl $f3 0x10000 ''
$f3b = New-GenFile 'f3b'; Add-DenySddl $f3b 0x10000 ''
$f3c = New-GenFile 'f3c'; Add-DenySddl $f3c 0x10000 ''
Add-Row 'G3-file-deny' '文件DENY(D)' (T-Del $f3) (T-IoDel $f3b) (T-Over $f3c) '可读不可删；清理必须解除 DENY'
Clear-Deny $f3; Clear-Deny $f3b; Clear-Deny $f3c

$t = Join-Path $P 'live.md'; [IO.File]::WriteAllText($t, 'LIVE', (New-Object Text.UTF8Encoding($false)))
Add-DenySddl $t 0x10000 ''
$r = Write-GuardText3 -Path $t -Content 'G4-PUBLISHED'
Add-Row 'G4-published' '发布产物 .new/.ok (ReadOnly)' (T-Del (Get-GenPath $t 1 'new')) (T-IoDel (Get-GenPath $t 1 'ok')) 'n/a' "method=$($r.Method) seq=$($r.Seq)"

$t5 = Join-Path $P 'live5.md'; [IO.File]::WriteAllText($t5, 'LIVE5', (New-Object Text.UTF8Encoding($false)))
Add-DenySddl $t5 0x10000 ''
$null = Write-GuardText3 -Path $t5 -Content 'G5-V1'
$null = Write-GuardText3 -Path $t5 -Content 'G5-V2'
$null = Get-GuardInventory -Path $t5
$cl = Remove-GuardGeneration3 -Path $t5 -Keep 0 -ConfirmToken DELETE
$left = @(Get-GuardInventory -Path $t5).Count
Add-Row 'G5-cleanup' '清理路径(解除属性+删)' $(if ($left -eq 0) { 'ALL-DELETED' } else { "LEFT=$left" }) 'n/a' 'n/a' "removed=$($cl.Removed.Count) warnings=$($cl.Warnings.Count)"

$csv = Join-Path 'D:\G22_CENTER\07_Deploy\G22-444R\evidence' 'p0_gen_protection.csv'
[IO.File]::WriteAllText($csv, (($rows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
$rows | Format-Table -AutoSize | Out-String -Width 220
Get-ChildItem -LiteralPath $Root -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object { Clear-Deny $_.FullName }
exit 0
