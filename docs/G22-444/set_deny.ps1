#Requires -Version 7.0
# 精确设置 DENY ACE（掩码可指定，可选 OI/CI 继承），用 SDDL 拼装以免 icacls 简写带入 SYNCHRONIZE。
param([string]$Path,[int]$Mask=0x10040,[switch]$Inherit,[switch]$Remove)
$me="$env:USERDOMAIN\$env:USERNAME"
$sid=(New-Object Security.Principal.NTAccount($me)).Translate([Security.Principal.SecurityIdentifier]).Value
$acl=Get-Acl -LiteralPath $Path
$sddl=$acl.GetSecurityDescriptorSddlForm('All')
$i=$sddl.IndexOf('D:'); $j=$sddl.IndexOf('S:',$i); if($j -lt 0){$j=$sddl.Length}
$pre=$sddl.Substring(0,$i)
$dacl=$sddl.Substring($i+2,$j-$i-2)
$post=$sddl.Substring($j)
# 保留 DACL 控制位（AI/PA/P 等），把 ACE 串单独剥出
$ctl=''
while($dacl -match '^(AI|PA|P)'){ $m=$Matches[1]; $ctl+=$m; $dacl=$dacl.Substring($m.Length) }
if($Remove){
  $dacl = ($dacl -replace '\(D;[^)]*'+[regex]::Escape($sid)+'\)','')
} else {
  $fl = if($Inherit){'OICI'}else{''}
  $ace = '(D;' + $fl + ';0x' + $Mask.ToString('X') + ';;;' + $sid + ')'
  $dacl = $ace + $dacl
}
$new = $pre + 'D:' + $ctl + $dacl + $post
$fs=New-Object Security.AccessControl.FileSecurity
$fs.SetSecurityDescriptorSddlForm($new)
Set-Acl -LiteralPath $Path -AclObject $fs
$chk=Get-Acl -LiteralPath $Path
$m=0; $fl2=''
foreach($x in ($chk.Access|Where-Object{$_.AccessControlType -eq 'Deny'}){ $m=$m -bor [int]$x.FileSystemRights; $fl2+="$($x.InheritanceFlags)/$($x.PropagationFlags) " }
"DENY {0} mask=0x{1:X} flags={2} target=0x{3:X}" -f $Path,$m,$fl2.Trim(),$Mask