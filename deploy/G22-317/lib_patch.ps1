# G22-317 公共校验库：编码/换行识别、按 patchspec 反向还原、字节级比对
# 被 precheck.ps1 与 verify.ps1 共同 dot-source；只读，不写任何生产文件
function Get-RawInfo([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { $enc = 'UTF16LE'; $t = [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2) }
  elseif ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { $enc = 'UTF8BOM'; $t = [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3) }
  else { $enc = 'UTF8'; $t = [Text.Encoding]::UTF8.GetString($b) }
  $step = if ($enc -eq 'UTF16LE') { 2 } else { 1 }
  $cr = 0; $lf = 0
  for ($i = 0; $i -lt $b.Length; $i += $step) {
    if ($b[$i] -eq 0x0A) {
      if ($i -ge $step -and $b[$i - $step] -eq 0x0D) { $cr++ } else { $lf++ }
    }
  }
  $eol = if ($cr -gt 0 -and $lf -eq 0) { 'CRLF' } elseif ($lf -gt 0 -and $cr -eq 0) { 'LF' } else { "混合(CRLF=$cr,LF=$lf)" }
  return @{ Bytes = $b; Text = $t; Enc = $enc; Eol = $eol; Cr = $cr; Lf = $lf }
}
function Get-Lines([string]$t) { return @($t -split "`r?`n") }
function Join-Lines([object]$lines, [string]$eol) {
  $e = if ($eol -eq 'CRLF') { "`r`n" } else { "`n" }
  return ($lines -join $e)
}
function Get-EncBytes([string]$t, [string]$enc) {
  $body = switch ($enc) {
    'UTF16LE' { [Text.Encoding]::Unicode.GetBytes($t) }
    'UTF8BOM' { [Text.Encoding]::UTF8.GetBytes($t) }
    default { (New-Object System.Text.UTF8Encoding($false)).GetBytes($t) }
  }
  $pre = switch ($enc) { 'UTF16LE' { [byte[]](0xFF, 0xFE) } 'UTF8BOM' { [byte[]](0xEF, 0xBB, 0xBF) } default { [byte[]]@() } }
  $out = New-Object byte[] ($pre.Length + $body.Length)
  [Array]::Copy($pre, 0, $out, 0, $pre.Length)
  [Array]::Copy($body, 0, $out, $pre.Length, $body.Length)
  return $out
}
function Get-Sha([byte[]]$b) {
  $sha = [Security.Cryptography.SHA256]::Create()
  return ([BitConverter]::ToString($sha.ComputeHash($b)) -replace '-', '')
}
# 把已打补丁的文本按 patchspec 反向还原，要求还原结果与 expectedBytes 完全一致
function Test-ReversePatch([string]$patchedPath, [object]$edits, [byte[]]$expectedBytes) {
  $info = Get-RawInfo $patchedPath
  $lines = New-Object System.Collections.Generic.List[string]
  foreach ($l in (Get-Lines $info.Text)) { $lines.Add($l) }
  $cursor = 0
  foreach ($e in $edits) {
    $new = @($e.new); $old = @($e.old)
    $hit = -1
    for ($i = $cursor; $i -le $lines.Count - $new.Count; $i++) {
      $m = $true
      for ($k = 0; $k -lt $new.Count; $k++) { if ($lines[$i + $k] -cne $new[$k]) { $m = $false; break } }
      if ($m) { $hit = $i; break }
    }
    if ($hit -lt 0) { return @{ ok = $false; msg = "$($e.tag) 在游标 $cursor 之后找不到新块" } }
    $lines.RemoveRange($hit, $new.Count)
    $lines.InsertRange($hit, [string[]]$old)
    $cursor = $hit + $old.Count
  }
  $restored = Get-EncBytes (Join-Lines $lines $info.Eol) $info.Enc
  if ($restored.Length -ne $expectedBytes.Length) { return @{ ok = $false; msg = "还原后长度 $($restored.Length) != 期望 $($expectedBytes.Length)" } }
  for ($i = 0; $i -lt $restored.Length; $i++) { if ($restored[$i] -ne $expectedBytes[$i]) { return @{ ok = $false; msg = "还原后字节在第 $i 字节起不一致" } } }
  return @{ ok = $true; msg = '逐字节还原成功'; enc = $info.Enc; eol = $info.Eol }
}
