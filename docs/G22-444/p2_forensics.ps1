#Requires -Version 7.0
# G22-444 P2：8 个 .guardtmp 残留逐件取证（只读，不删不改）
param([string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-444\evidence')

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$targets = @(
  @{ Root='D:\G22_CENTER\03_Project_Memory'; Name='01_当前项目状态.md' }
  @{ Root='D:\G22_CENTER\03_Project_Memory'; Name='02_历史工作总账.md' }
  @{ Root='D:\G22_CENTER\03_Project_Memory'; Name='03_修改变更记录.md' }
  @{ Root='D:\G22_CENTER\03_Project_Memory'; Name='05_失败尝试与纠正记录.md' }
  @{ Root='D:\G22_CENTER\03_Project_Memory'; Name='08_测试验收记录.md' }
  @{ Root='D:\G22_CENTER\03_Project_Memory'; Name='09_待办与后续计划.md' }
  @{ Root='D:\G22_CENTER\03_Project_Memory\每日工作日志'; Name='2026-12-28.md' }
  @{ Root='D:\g20s2\docs'; Name='G20魔改知识档案.md' }
)

function HashOf([string]$p) { return (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function LenOf([string]$p) { return (Get-Item -LiteralPath $p).Length }

$rows = @()
foreach ($t in $targets) {
  $tmp = Join-Path $t.Root ($t.Name + '.guardtmp')
  $dst = Join-Path $t.Root $t.Name
  if (-not (Test-Path -LiteralPath $tmp)) { continue }
  $fi = Get-Item -LiteralPath $tmp
  $tmpLen = $fi.Length
  $tmpHash = HashOf $tmp
  $row = [ordered]@{
    Target = $dst; Tmp = $tmp
    TmpBytes = $tmpLen; TmpSHA256 = $tmpHash
    TmpCreated = $fi.CreationTime.ToString('yyyy-MM-dd HH:mm:ss.fff')
    TmpModified = $fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')
    TmpAccessed = $fi.LastAccessTime.ToString('yyyy-MM-dd HH:mm:ss.fff')
    TargetExists = (Test-Path -LiteralPath $dst)
    TargetBytes = $null; TargetSHA256 = $null; SameHash = $null
    Class = ''; PrefixMatch = $null; TmpH2 = $null; TargetH2 = $null
  }
  if ($row.TargetExists) {
    $row.TargetBytes = LenOf $dst
    $row.TargetSHA256 = HashOf $dst
    $row.SameHash = ($row.TargetSHA256 -eq $tmpHash)
  }
  # 分类：完全一致 / 前 N 字节前缀一致（被截断的写中途残留）/ 完全无关
  $tb = [IO.File]::ReadAllBytes($tmp)
  $row.TmpH2 = ([regex]::Matches([Text.Encoding]::UTF8.GetString($tb), '(?m)^## ')).Count
  if ($row.TargetExists) {
    $db = [IO.File]::ReadAllBytes($dst)
    $row.TargetH2 = ([regex]::Matches([Text.Encoding]::UTF8.GetString($db), '(?m)^## ')).Count
    $n = [Math]::Min($tb.Length, $db.Length)
    $same = $true
    for ($i = 0; $i -lt $n; $i++) { if ($tb[$i] -ne $db[$i]) { $same = $false; break } }
    $row.PrefixMatch = $same
  }
  $row.Class = if ($row.SameHash) { 'COMPLETE-SAME-AS-TARGET' }
               elseif ($row.PrefixMatch -eq $true -and $tmpLen -lt $row.TargetBytes) { 'PREFIX-TRUNCATED' }
               elseif ($row.PrefixMatch -eq $true) { 'HIGHER-VERSION-SAME-PREFIX' }
               else { 'DIVERGED' }
  $rows += [pscustomobject]$row
}

$csv = Join-Path $OutDir 'p2_guardtmp.csv'
($rows | ConvertTo-Csv -NoTypeInformation) -join "`n" | ForEach-Object { [IO.File]::WriteAllText($csv, $_, $utf8) }
$rows | Format-Table Target,TmpBytes,TmpCreated,TargetBytes,Class,PrefixMatch,TmpH2,TargetH2 -AutoSize | Out-String -Width 400
"CSV: $csv  rows=$($rows.Count)"