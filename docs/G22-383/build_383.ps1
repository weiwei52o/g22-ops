# G22-383 构建候选包：只读生产三页 -> 用核心 v2 替换 379 核心 -> payload（不写生产）
$ErrorActionPreference = 'Stop'
$Out  = '<DEPLOY-ROOT>\G22-383'
$Prod = '<SERVER-ROOT>\wwwroot\web\gm'
$Pay  = Join-Path $Out 'payload\gm'
$Work = Join-Path $Out 'work'
$Ev   = Join-Path $Out 'EVIDENCE'
foreach ($d in @($Pay, $Work, $Ev)) { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }

$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok, $msg) { $script:rows.Add(('  ' + $(if ($ok) { 'PASS' } else { 'FAIL' }) + '  ' + $msg)); if (-not $ok) { $script:fail++ } }

$BASE = @{
  'default.aspx' = '1FB1F854（前 8 位；完整值仅本地保留）'
  'dl.aspx'      = '6DC589E5（前 8 位；完整值仅本地保留）'
  'dlzip.aspx'   = '081C776F（前 8 位；完整值仅本地保留）'
}
function Read-Text([string]$path) {
  $b = [IO.File]::ReadAllBytes($path)
  $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
  $off = if ($bom) { 3 } else { 0 }
  [pscustomobject]@{ Text = [Text.Encoding]::UTF8.GetString($b, $off, $b.Length - $off); Bom = $bom; Bytes = $b.Length; Hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash }
}
$oldCore = [IO.File]::ReadAllText((Join-Path $Out 'src\guard_block_382.txt'), [Text.Encoding]::UTF8).Replace("`r`n", "`n")
$newCore = [IO.File]::ReadAllText((Join-Path $Out 'src\guard_block_v2.txt'), [Text.Encoding]::UTF8).Replace("`r`n", "`n")

$rows.Add("G22-383 构建（G22-379 核心 -> v2：D1 上限淘汰 + D2 写失败 fail-closed）  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$rows.Add("  382 核心 $($oldCore.Length) 字符 / v2 核心 $($newCore.Length) 字符")

foreach ($f in @('default.aspx', 'dl.aspx', 'dlzip.aspx')) {
  $src = Join-Path $Prod $f
  $o = Read-Text $src
  Chk ($o.Hash -eq $BASE[$f]) "生产 $f 当前哈希=382 部署值（实际 $($o.Hash.Substring(0,8))…）"
  Copy-Item -LiteralPath $src -Destination (Join-Path $Work "$f.BASE382") -Force
  $t = $o.Text
  $n = ([regex]::Matches($t, [regex]::Escape($oldCore))).Count
  Chk ($n -eq 1) "$f 旧核心原样命中 1 次（实际 $n）"
  if ($n -ne 1) { continue }
  $t = $t.Replace($oldCore, $newCore)
  # 结构断言
  Chk (([regex]::Matches($t, [regex]::Escape($newCore))).Count -eq 1) "$f 新核心就位唯一"
  Chk (([regex]::Matches($t, 'GMFAIL_PERSIST_MIN')).Count -ge 3) "$f 含 D2 常量与用法"
  Chk (([regex]::Matches($t, 'GmFailWritable')).Count -ge 2) "$f 含可写性探测（定义 + 调用）"
  Chk (([regex]::Matches($t, 'GmFailWrite\(map, nip\)')).Count -eq 1) "$f GmFailRegister 传 keepKey"
  Chk (([regex]::Matches($t, 'keepKey')).Count -ge 3) "$f GmFailWrite 含 keepKey 淘汰逻辑"
  Chk ($t.Contains("`r`n") -and ([regex]::Matches($t, "`r`n")).Count -eq ([regex]::Matches($o.Text, "`r`n")).Count) "$f 未新增 CRLF（原 $(([regex]::Matches($o.Text, "`r`n")).Count) 处）"
  $enc = New-Object Text.UTF8Encoding($o.Bom)
  [IO.File]::WriteAllText((Join-Path $Pay $f), $t, $enc)
  $c = Read-Text (Join-Path $Pay $f)
  Chk ($c.Bom -eq $o.Bom) "$f BOM 与原件一致（BOM=$($o.Bom)）"
  Chk ($c.Bytes -gt $o.Bytes) "$f 体积增加 $($o.Bytes) -> $($c.Bytes) B"
}

# 三页核心逐字一致（去缩进归一后）
$norm = @{}
foreach ($f in @('default.aspx', 'dl.aspx', 'dlzip.aspx')) {
  $txt = [IO.File]::ReadAllText((Join-Path $Pay $f), [Text.Encoding]::UTF8)
  $i = $txt.IndexOf('    // ===== 20261225 G22-379')
  Chk ($i -ge 0) "$f 找到核心起始标记"
  $blk = $txt.Substring($i, $newCore.Length)
  $n2 = ($blk -replace '(?m)^\s+', '')
  $norm[$f] = ($n2 -replace "`r", '')
}
$h = @{}; foreach ($k in $norm.Keys) { $h[$k] = (Get-FileHash -InputStream ([IO.MemoryStream]::new([Text.Encoding]::UTF8.GetBytes($norm[$k]))) -Algorithm SHA256).Hash }
Chk (($h.Values | Select-Object -Unique).Count -eq 1) "三页核心归一化后逐字相同（$($h['default.aspx'].Substring(0,12))…）"

$rows.Add('')
$rows.Add('候选哈希（payload）：')
foreach ($f in @('default.aspx', 'dl.aspx', 'dlzip.aspx')) {
  $p = Join-Path $Pay $f
  $rows.Add("  $f = $((Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash)  $((Get-Item -LiteralPath $p).Length) B")
}
$rows.Add("构建 FAIL=$fail")
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $Ev '01-build.txt') -Encoding utf8
$txt
exit $(if ($fail -gt 0) { 1 } else { 0 })
