#Requires -Version 5.1
<#
G22-Permanent-Memory 完整 TXT 迁移包 · 解包/校验/恢复工具（独立运行，不依赖 mem.ps1）

用法：
  pwsh -File Restore-G22FullPack.ps1 -Pack "包.txt" -VerifyOnly
  pwsh -File Restore-G22FullPack.ps1 -Pack "包.txt" -Out "D:\临时\重建"

退出码：0 = 成功；2 = 校验/恢复失败（会明确指出是缺标记、截断、长度不符、SHA256 不符、JSON 解析失败还是脚本语法错误）
本工具只做文件级恢复与校验，不启动任何服务、不连接游戏环境。
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string]$Pack,
  [string]$Out = '',
  [switch]$VerifyOnly
)

$ErrorActionPreference = 'Stop'
$MB = '@G22PACK FILE ' + 'BEGIN|'
$MP = '@G22PACK PAYLOAD'
$ME = '@G22PACK FILE ' + 'END|'

function Die([string]$msg) {
  Write-Host ("FAIL: " + $msg) -ForegroundColor Red
  exit 2
}

if (-not (Test-Path -LiteralPath $Pack)) { Die "找不到迁移包: $Pack" }
$bytes = [System.IO.File]::ReadAllBytes($Pack)
$s = [System.Text.Encoding]::GetEncoding(28591).GetString($bytes)
$hasher = [System.Security.Cryptography.SHA256]::Create()

$cursor = 0
$entries = New-Object System.Collections.ArrayList

while ($true) {
  $i = $s.IndexOf($MB, $cursor, [System.StringComparison]::Ordinal)
  if ($i -lt 0) { break }
  $le = $s.IndexOf("`n", $i)
  if ($le -lt 0) { Die "BEGIN 行不完整（包被截断）" }
  $meta = $s.Substring($i + $MB.Length, $le - $i - $MB.Length)
  $f = $meta.Split('|')
  if ($f.Count -ne 5) { Die ("BEGIN 行损坏（字段数 {0}）: {1}" -f $f.Count, $meta) }
  $rel = $f[0]
  $sha = $f[1]
  $size = 0
  if (-not [int]::TryParse($f[2], [ref]$size)) { Die "字节数字段非法: $rel" }
  $enc = $f[3]
  $nl = $f[4]

  $pl = $le + 1
  $want = $MP + "`n"
  if ($pl + $want.Length -gt $s.Length) { Die "PAYLOAD 行缺失（包被截断）: $rel" }
  if ([string]::CompareOrdinal($s, $pl, $want, 0, $want.Length) -ne 0) { Die "缺少 PAYLOAD 行: $rel" }
  $start = $pl + $want.Length

  $endMark = "`n" + $ME + $rel + "|" + $sha + "`n"
  $e = $s.IndexOf($endMark, $start, [System.StringComparison]::Ordinal)
  if ($e -lt 0) { Die ("缺 END 标记（截断，或正文被改动导致 SHA256 与标记不符）: " + $rel) }
  $len = $e - $start
  if ($len -ne $size) { Die ("长度不符: $rel 声明 $size 实际 $len") }

  $pb = New-Object byte[] $len
  [Array]::Copy($bytes, $start, $pb, 0, $len)
  $h = [System.BitConverter]::ToString($hasher.ComputeHash($pb)).Replace('-', '').ToLower()
  if ($h -ne $sha.ToLower()) { Die ("SHA256 不符: $rel 声明 $sha 实际 $h") }

  if ($rel -like '*.json') {
    try { [void]([System.Text.Encoding]::UTF8.GetString($pb) | ConvertFrom-Json) }
    catch { Die ("JSON 解析失败: " + $rel + " :: " + $_.Exception.Message) }
  }
  if ($rel -like '*.ps1') {
    $tk = $null; $er = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput([System.Text.Encoding]::UTF8.GetString($pb), [ref]$tk, [ref]$er)
    if ($er -and $er.Count -gt 0) { Die ("PowerShell 语法错误: " + $rel + " :: " + $er[0].Message) }
  }

  [void]$entries.Add([pscustomobject]@{ Rel = $rel; Sha = $sha; Size = $size; Enc = $enc; Nl = $nl; Bytes = $pb })
  $cursor = $e + $endMark.Length
}

if ($entries.Count -eq 0) { Die "包内未找到任何文件块（不是本格式的迁移包）" }
if ($entries.Count -lt 5) { Die ("文件块不足：只找到 {0} 个，G22 完整包应为 5 个（SKILL.md/config.json/mem.ps1/Restore-G22FullPack.ps1/AGENTS.md）" -f $entries.Count) }

Write-Host ("找到 {0} 个文件块" -f $entries.Count) -ForegroundColor Cyan
foreach ($x in $entries) { Write-Host ("  {0}  {1,8} B  {2}  [{3}/{4}]" -f $x.Sha.ToUpper().Substring(0, 16), $x.Size, $x.Rel, $x.Enc, $x.Nl) }

if ($VerifyOnly) {
  Write-Host ("VERIFY PASS：{0} 个文件块长度与 SHA256 全部一致，JSON/脚本语法均通过" -f $entries.Count) -ForegroundColor Green
  exit 0
}
if (-not $Out) { Die "未指定 -Out，也未使用 -VerifyOnly" }

foreach ($x in $entries) {
  $target = Join-Path $Out ($x.Rel -replace '/', '\')
  $dir = Split-Path -Parent $target
  if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
  [System.IO.File]::WriteAllBytes($target, $x.Bytes)
  $now = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLower()
  if ($now -ne $x.Sha.ToLower()) { Die ("写出后校验失败: " + $target) }
  Write-Host ("恢复 {0} -> {1}" -f $x.Sha.ToUpper().Substring(0, 16), $target) -ForegroundColor Green
}

Write-Host ("RESTORE PASS：{0} 个文件写入 {1}，逐文件哈希一致" -f $entries.Count, $Out) -ForegroundColor Green
Write-Host "下一步：①按包内「必须先改的地方」改 config.json 的路径字段 ②mem.ps1 -Action init ③mem.ps1 -Action baseline ④mem.ps1 -Action check ⑤mem.ps1 -Action selfcheck ⑥mem.ps1 -Action skillseal 重建本机封条"
exit 0
