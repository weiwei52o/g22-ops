param(
  [string]$OldManifest,
  [string]$NewManifest,
  [switch]$Quiet
)
# 增量发布闸门：对比新旧 files.txt，任何 package/*.pack 的大小变化 = 客户端会退回整包下载。
# 用法：
#   pwsh -NoProfile -File 校验增量发布.ps1 -OldManifest <旧 files.txt> -NewManifest <新 files.txt>
# 退出码：0 全等长（可发）；1 有包大小变化（禁止发布，必须先改成等长补丁）；2 参数错误

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $OldManifest) -or -not (Test-Path -LiteralPath $NewManifest)) {
  Write-Host "参数错误：清单文件不存在" -ForegroundColor Red
  exit 2
}

function Read-Manifest([string]$p) {
  $h = @{}
  foreach ($line in [IO.File]::ReadAllLines($p)) {
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    $parts = $line.Split('|')
    if ($parts.Count -lt 2) { continue }
    $rel = $parts[0]
    $len = 0L
    [void][int64]::TryParse($parts[1], [ref]$len)
    $h[$rel] = [pscustomobject]@{ Len = $len; Sha = ($parts.Count -ge 3 ? $parts[2] : ''); Flag = ($parts.Count -ge 4 ? $parts[3] : '') }
  }
  return $h
}

$old = Read-Manifest $OldManifest
$new = Read-Manifest $NewManifest

$rows = @()
foreach ($k in $new.Keys) {
  if ($k -notmatch '^package/.+\.pack$') { continue }
  $n = $new[$k]
  if (-not $old.ContainsKey($k)) {
    $rows += [pscustomobject]@{ 文件 = $k; 旧大小 = '-'; 新大小 = $n.Len; 结果 = 'FAIL(新增包)' }
    continue
  }
  $o = $old[$k]
  if ($o.Len -ne $n.Len) {
    $rows += [pscustomobject]@{ 文件 = $k; 旧大小 = $o.Len; 新大小 = $n.Len; 结果 = ('FAIL(大小变化 ' + ($n.Len - $o.Len) + ' B)') }
  }
  elseif ($o.Sha -ne $n.Sha) {
    $rows += [pscustomobject]@{ 文件 = $k; 旧大小 = $o.Len; 新大小 = $n.Len; 结果 = 'PASS(等长,内容变化)' }
  }
}

# 消失的包也算变化
foreach ($k in $old.Keys) {
  if ($k -notmatch '^package/.+\.pack$') { continue }
  if (-not $new.ContainsKey($k)) {
    $rows += [pscustomobject]@{ 文件 = $k; 旧大小 = $old[$k].Len; 新大小 = '-'; 结果 = 'FAIL(包被删)' }
  }
}

if (-not $Quiet) {
  if ($rows.Count -eq 0) {
    Write-Host "[增量闸门] 本次没有 pack 变化（PASS）" -ForegroundColor Green
  } else {
    $rows | Format-Table -AutoSize
  }
}

$bad = @($rows | Where-Object { $_.结果 -like 'FAIL*' })
if ($bad.Count -gt 0) {
  Write-Host ""
  Write-Host ("[增量闸门] 判定 FAIL：" + $bad.Count + " 个包大小变化 —— 客户端会退回整包下载，禁止发布。" ) -ForegroundColor Red
  Write-Host "处理：把补丁改成等长原地写（新条目 cs ≤ 旧 cs，原地覆盖 + 只改条目头，不动 524 数据区总长、不动文件长度）。" -ForegroundColor Yellow
  exit 1
}
Write-Host "[增量闸门] 判定 PASS：所有包大小不变，客户端只下变化块。" -ForegroundColor Green
exit 0
