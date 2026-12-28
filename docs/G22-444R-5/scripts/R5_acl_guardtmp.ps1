#Requires -Version 7.0
<#
  G22-444R-5 · 只读取证：ACL / 身份 / guardtmp
  不修改任何 ACL、不创建账户、不删除任何 guardtmp
#>
param([string]$Out = 'D:\G22_CENTER\07_Deploy\G22-444R-5\evidence')
$ErrorActionPreference = 'Continue'
New-Item -ItemType Directory -Path $Out -Force | Out-Null
$utf8 = New-Object Text.UTF8Encoding($false)

# ---------- 1) 当前身份 ----------
$id = @(
  "whoami = $(whoami)",
  "is_admin = $((New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))",
  "user_sid = $([Security.Principal.WindowsIdentity]::GetCurrent().User.Value)"
)
[IO.File]::WriteAllLines((Join-Path $Out 'E_A_identity.txt'), $id, $utf8)

# ---------- 2) 本地账户（只读列举，不创建） ----------
$users = @()
try {
  foreach ($u in (Get-LocalUser)) {
    $users += [pscustomobject]@{ Name = $u.Name; Enabled = $u.Enabled; Description = $u.Description; LastLogon = $u.LastLogon; SID = $u.SID.Value }
  }
} catch { $users += [pscustomobject]@{ Name = "ERR:$($_.Exception.Message)"; Enabled = ''; Description = ''; LastLogon = ''; SID = '' } }
$users | Export-Csv -LiteralPath (Join-Path $Out 'E_B_localusers.csv') -NoTypeInformation -Encoding utf8

# ---------- 3) ACL 矩阵 ----------
$aclTargets = @(
  'D:\G22_CENTER\03_Project_Memory',
  'D:\G22_CENTER\03_Project_Memory\_registry',
  'D:\G22_CENTER\05_Tools\Scripts\_tools',
  'D:\g20s2\docs'
)
$aclRows = @()
foreach ($p in $aclTargets) {
  if (-not (Test-Path -LiteralPath $p)) { continue }
  $acl = Get-Acl -LiteralPath $p
  $aclRows += [pscustomobject]@{ Target = $p; Kind = 'DIR'; Owner = $acl.Owner; AreAccessRulesProtected = $acl.AreAccessRulesProtected; Group = $acl.Group; SDDL = $acl.Sddl }
  foreach ($r in $acl.Access) {
    $aclRows += [pscustomobject]@{ Target = $p; Kind = 'ACE'; Identity = $r.IdentityReference.Value; Rights = $r.FileSystemRights.ToString(); Type = $r.AccessControlType.ToString(); Inherited = $r.IsInherited; InheritanceFlags = $r.InheritanceFlags.ToString(); Propagation = $r.PropagationFlags.ToString() }
  }
}
$aclRows | Export-Csv -LiteralPath (Join-Path $Out 'E_C_acl.csv') -NoTypeInformation -Encoding utf8

# 关键文件级 ACE（台账/知识档案/工具脚本）
$fileAcl = @()
foreach ($f in @('D:\G22_CENTER\03_Project_Memory\01_当前项目状态.md', 'D:\G22_CENTER\03_Project_Memory\_registry\events.jsonl', 'D:\g20s2\docs\G20魔改知识档案.md', 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1')) {
  if (-not (Test-Path -LiteralPath $f)) { continue }
  $a = Get-Acl -LiteralPath $f
  $fileAcl += [pscustomobject]@{ Target = $f; Owner = $a.Owner; Protected = $a.AreAccessRulesProtected }
  foreach ($r in $a.Access) {
    $fileAcl += [pscustomobject]@{ Target = $f; Identity = $r.IdentityReference.Value; Rights = $r.FileSystemRights.ToString(); Type = $r.AccessControlType.ToString(); Inherited = $r.IsInherited }
  }
}
$fileAcl | Export-Csv -LiteralPath (Join-Path $Out 'E_C2_file_acl.csv') -NoTypeInformation -Encoding utf8

# icacls 原始输出（含 DENY 标记、继承标记）
$icacls = @()
foreach ($p in $aclTargets) {
  if (-not (Test-Path -LiteralPath $p)) { continue }
  $icacls += "=== $p ==="
  $icacls += (& icacls $p 2>&1 | Out-String).Trim()
}
[IO.File]::WriteAllLines((Join-Path $Out 'E_C3_icacls.txt'), $icacls, $utf8)

# ---------- 4) 8 个 guardtmp 明细 ----------
$g = @(Get-ChildItem -LiteralPath 'D:\G22_CENTER\03_Project_Memory' -Recurse -Force -Filter '*.guardtmp') + @(Get-ChildItem -LiteralPath 'D:\g20s2\docs' -Force -Filter '*.guardtmp')
$gRows = @()
foreach ($f in $g) {
  $target = $f.FullName.Substring(0, $f.FullName.Length - '.guardtmp'.Length)
  $tExists = Test-Path -LiteralPath $target
  $tLen = 0; $tSha = ''
  if ($tExists) { $tLen = (Get-Item -LiteralPath $target).Length; $tSha = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash }
  $gRows += [pscustomobject]@{
    Guardtmp      = $f.FullName
    Bytes         = $f.Length
    LastWrite     = $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    Owner         = (Get-Acl -LiteralPath $f.FullName).Owner
    Sha256        = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    Target        = $target
    TargetExists  = $tExists
    TargetBytes   = $tLen
    TargetSha256  = $tSha
    SameBytes     = ($tExists -and $tLen -eq $f.Length)
    SameHash      = ($tExists -and $tSha -eq (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash)
    ReadOnlyAttr  = ($f.Attributes -band [IO.FileAttributes]::ReadOnly) -ne 0
    TargetReadOnly= ($tExists -and ((Get-Item -LiteralPath $target).Attributes -band [IO.FileAttributes]::ReadOnly) -ne 0)
  }
}
$gRows | Export-Csv -LiteralPath (Join-Path $Out 'E_D_guardtmp.csv') -NoTypeInformation -Encoding utf8

# ---------- 5) 正式 _quarantine / _registry 存在性 ----------
$probe = @()
foreach ($p in @(
  'D:\G22_CENTER\03_Project_Memory\_quarantine',
  'D:\G22_CENTER\03_Project_Memory\_registry\txn_journal.jsonl',
  'D:\G22_CENTER\03_Project_Memory\_registry\id_reservations.jsonl',
  'D:\G22_CENTER\03_Project_Memory\_registry\hashes.json',
  'D:\G22_CENTER\08_Original_Backups\LedgerSnapshots\_prewrite')) {
  $e = Test-Path -LiteralPath $p
  $item = if ($e) { Get-Item -LiteralPath $p } else { $null }
  $probe += "$p`tEXISTS=$e`tBYTES=$(if($item -and -not $item.PSIsContainer){$item.Length}else{'DIR'})`tMTIME=$(if($item){$item.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')}else{''})"
}
[IO.File]::WriteAllLines((Join-Path $Out 'E_E_formal_paths.txt'), $probe, $utf8)

"ACL_ROWS=$($aclRows.Count) FILE_ACL_ROWS=$($fileAcl.Count) GUARDTMP=$($gRows.Count) USERS=$($users.Count)"
