# G22-385 差异对照（原件 vs 候选，逐行）
$ErrorActionPreference = 'Stop'
$Root = '<CENTER>\07_Deploy\G22-385'
$Ev = Join-Path $Root 'EVIDENCE'
$rows = New-Object System.Collections.Generic.List[string]
function Get-Enc([byte[]]$b) {
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return 'utf-16LE' }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return 'utf-8' }
  return 'utf-8'
}
$rows.Add("G22-385 DIFF（原件 vs 候选）  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
foreach ($s in 'ch1','house') {
  foreach ($n in '794013_Final.mint','780406_G22_Clue_Tracking_2.mint') {
    $a = Join-Path $Root "backup\$s\$n"; $b = Join-Path $Root "payload\$s\$n"
    $ba = [IO.File]::ReadAllBytes($a); $bb = [IO.File]::ReadAllBytes($b)
    $enc = Get-Enc $ba
    $ta = [IO.File]::ReadAllText($a); $tb = [IO.File]::ReadAllText($b)
    $la = $ta -split "`r`n"; $lb = $tb -split "`r`n"
    $rows.Add("")
    $rows.Add("================ [$s] $n ================")
    $rows.Add("编码=$enc  BOM=$([BitConverter]::ToString($ba[0..1]))  字节 $($ba.Length) -> $($bb.Length)  行数 $($la.Count) -> $($lb.Count)")
    $rows.Add("SHA256 原 = $((Get-FileHash -LiteralPath $a -Algorithm SHA256).Hash)")
    $rows.Add("SHA256 新 = $((Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash)")
    if ($la.Count -ne $lb.Count) { throw "行数变化 $s/$n" }
    for ($i = 0; $i -lt $la.Count; $i++) {
      if ($la[$i] -ne $lb[$i]) {
        $rows.Add(("  @@ L{0}" -f ($i + 1)))
        $rows.Add("  - $($la[$i])")
        $rows.Add("  + $($lb[$i])")
      }
    }
  }
}
$t = $rows -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Ev '03-diff.txt'), $t, (New-Object Text.UTF8Encoding($false)))
$t
