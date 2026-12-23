$ErrorActionPreference = 'Stop'
$Prod = 'D:\G22_CENTER\01_Server\Production'
$StageRoot = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-289'

# 1) 清空并从正式环境重新取原始件（只读复制）
if (Test-Path -LiteralPath (Join-Path $StageRoot 'stage')) { Remove-Item -LiteralPath (Join-Path $StageRoot 'stage') -Recurse -Force }
New-Item -ItemType Directory -Path (Join-Path $StageRoot 'stage') -Force | Out-Null

$pat = '^(200000[1-7]|200200[1-7])'
$copied = 0
foreach ($f in (Get-ChildItem "$Prod\GameServer64_ch1\data\script\dungeon2" -File | Where-Object { $_.Name -match $pat })) {
    Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $StageRoot ('stage\' + $f.Name)) -Force; $copied++
}
foreach ($f in (Get-ChildItem "$Prod\GameServer64_ch1\data\db\GameQuest\ShadowMission" -File | Where-Object { $_.Name -match $pat })) {
    Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $StageRoot ('stage\' + $f.Name)) -Force; $copied++
}
foreach ($n in @('daiyi2.mint','kanna4.mint')) {
    Copy-Item -LiteralPath "$Prod\GameServer64_ch1\data\script\Zhengzong\enternpc\$n" -Destination (Join-Path $StageRoot ('stage\' + $n)) -Force; $copied++
}
Write-Output ("重新取原始件: $copied 个")

# 2) 应用替换（UTF-16LE + BOM，参数为 bigEndian=false, byteOrderMark=true）
$rules = Get-Content -LiteralPath (Join-Path $StageRoot 'rules.json') -Raw -Encoding utf8 | ConvertFrom-Json
$encRead = New-Object System.Text.UnicodeEncoding($false, $true)
$encWrite = New-Object System.Text.UnicodeEncoding($false, $true)
$out = New-Object System.Collections.Generic.List[string]
$fail = 0

function CountOf([string]$text, [string]$needle) {
    if ([string]::IsNullOrEmpty($needle)) { return 0 }
    $n = 0; $i = 0
    while (($i = $text.IndexOf($needle, $i, [System.StringComparison]::Ordinal)) -ge 0) { $n++; $i += $needle.Length }
    return $n
}

foreach ($item in $rules.caption) {
    $p = Join-Path $StageRoot ('stage\' + $item.file)
    $t = [System.IO.File]::ReadAllText($p, $encRead)
    $c1 = CountOf $t $item.old
    $c2 = CountOf $t $item.old2
    if (($c1 -ne 1) -or ($c2 -ne 1)) { $out.Add(('FAIL caption {0} zh={1} ko={2}' -f $item.file, $c1, $c2)); $fail++; continue }
    $t = $t.Replace($item.old, $item.new).Replace($item.old2, $item.new2)
    [System.IO.File]::WriteAllText($p, $t, $encWrite)
    $out.Add(('OK   caption {0}' -f $item.file))
}

foreach ($item in $rules.desc) {
    $p = Join-Path $StageRoot ('stage\' + $item.file)
    $t = [System.IO.File]::ReadAllText($p, $encRead)
    $c = CountOf $t $item.old
    if ($c -ne 1) { $out.Add(('FAIL desc {0} hit={1}' -f $item.file, $c)); $fail++; continue }
    $t = $t.Replace($item.old, $item.new)
    [System.IO.File]::WriteAllText($p, $t, $encWrite)
    $out.Add(('OK   desc {0}' -f $item.file))
}

foreach ($item in $rules.npc) {
    $p = Join-Path $StageRoot ('stage\' + $item.file)
    $t = [System.IO.File]::ReadAllText($p, $encRead)
    $names = $item.PSObject.Properties.Name
    if ($names -contains 'anchor') {
        $c = CountOf $t $item.anchor
        if ($c -ne 1) { $out.Add(('FAIL npc-append {0} hit={1}' -f $item.file, $c)); $fail++; continue }
        $t = $t.Replace($item.anchor, ($item.anchor + "`r`n" + ($item.append -join "`r`n")))
        [System.IO.File]::WriteAllText($p, $t, $encWrite)
        $out.Add(('OK   npc-append {0} +{1}' -f $item.file, $item.append.Count))
    }
    else {
        $c = CountOf $t $item.old
        if ($c -ne 1) { $out.Add(('FAIL npc-replace {0} hit={1}' -f $item.file, $c)); $fail++; continue }
        $t = $t.Replace($item.old, $item.new)
        [System.IO.File]::WriteAllText($p, $t, $encWrite)
        $out.Add(('OK   npc-replace {0}' -f $item.file))
    }
}

[System.IO.File]::WriteAllLines((Join-Path $StageRoot 'apply.log'), $out, (New-Object System.Text.UTF8Encoding($false)))
$out | ForEach-Object { $_ }
Write-Output ('--- FAIL COUNT = ' + $fail + ' ---')
