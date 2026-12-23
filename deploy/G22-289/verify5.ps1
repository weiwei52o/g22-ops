$ErrorActionPreference = 'Stop'
$Prod = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data'
$StageRoot = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-289'
$stage = Join-Path $StageRoot 'stage'
$encR = New-Object System.Text.UnicodeEncoding($false, $true)
$rules = Get-Content -LiteralPath (Join-Path $StageRoot 'rules.json') -Raw -Encoding utf8 | ConvertFrom-Json
$bad = 0

function BareLf([string]$p) {
    $b = [System.IO.File]::ReadAllBytes($p); $pos = @(); $ln = 1
    for ($i = 0; $i -lt $b.Length - 3; $i += 2) {
        if ($b[$i] -eq 0x0A -and $b[$i + 1] -eq 0x00) {
            if ($i -ge 2 -and $b[$i - 2] -eq 0x0D -and $b[$i - 1] -eq 0x00) { $ln++ } else { $pos += $ln }
        }
    }
    return $pos
}

foreach ($f in @('daiyi2.mint', 'kanna4.mint')) {
    $app = @(); $reps = @()
    foreach ($r in $rules.npc) {
        if ($r.file -ne $f) { continue }
        if ($r.PSObject.Properties.Name -contains 'anchor') { $app += $r.append } else { $reps += $r }
    }
    $appSet = @{}; foreach ($x in $app) { $appSet[$x] = $true }

    $t = [System.IO.File]::ReadAllText((Join-Path $Prod ('script\Zhengzong\enternpc\' + $f)), $encR)
    $expect = $t
    foreach ($rp in $reps) { $expect = $expect.Replace($rp.old, $rp.new) }
    $exp = $expect -split "`r`n"

    $t2 = [System.IO.File]::ReadAllText((Join-Path $stage $f), $encR)
    $new = $t2 -split "`r`n"
    $keep = New-Object System.Collections.Generic.List[string]
    $removed = 0
    foreach ($line in $new) { if ($appSet.ContainsKey($line)) { $removed++; continue } ; $keep.Add($line) }

    $same = ($keep.Count -eq $exp.Count)
    $firstDiff = ''
    if ($same) {
        for ($i = 0; $i -lt $exp.Count; $i++) { if ($exp[$i] -cne $keep[$i]) { $same = $false; $firstDiff = ('第{0}行 期望[{1}] 实得[{2}]' -f ($i + 1), $exp[$i].Trim(), $keep[$i].Trim()); break } }
    }
    else { $firstDiff = ('行数 期望{0} 实得{1}' -f $exp.Count, $keep.Count) }
    $ok = $same -and ($removed -eq $app.Count)
    if (-not $ok) { $bad++ }
    Write-Output ('[npc] {0,-14} 原文{1}行 +14插入 = 新{2}行 ; 剔除{3}行后与「原文+{4}处替换」逐行一致={5}  {6}' -f $f, ($exp.Count), $new.Count, $removed, $reps.Count, $same, $(if ($ok) { 'PASS' } else { 'FAIL ' + $firstDiff }))
    Write-Output ('       真实裸LF: 原={0} 新={1}' -f ((BareLf (Join-Path $Prod ('script\Zhengzong\enternpc\' + $f))) -join ','), ((BareLf (Join-Path $stage $f)) -join ','))
}
Write-Output ('--- BAD = ' + $bad + ' ---')
