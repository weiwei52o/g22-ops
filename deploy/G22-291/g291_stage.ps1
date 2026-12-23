# G22-291 stage：关闭 14 个私服原创副本 NPC 入口（dai 征伐 7 / kanna 之魂 7）
# 只注释提示面板的 button 行 + 改 kanna 两句引导文案；不动任何 CreateAndEnterDungeon2 逻辑
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$work = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-291'
$enc  = New-Object System.Text.UnicodeEncoding($false, $true)   # UTF-16LE + BOM
$rows = @()

function Get-Rel([string]$t) {
    $n = 0
    foreach ($l in ($t -split "`r`n")) {
        $s = $l.TrimStart()
        if ($s.StartsWith('//')) { continue }
        if ($l -match '<button' -and $l -match "keyword='@dun0[1-7]'") { $n++ }
    }
    return $n
}

foreach ($srv in @('GameServer64_ch1', 'GameServer64_house')) {
    foreach ($name in @('daiyi2.mint', 'kanna4.mint')) {
        $rel  = "data\script\Zhengzong\enternpc\$name"
        $src  = Join-Path $prod "$srv\$rel"
        $bDst = Join-Path $work "backup\$srv"
        $sDst = Join-Path $work "stage\$srv"
        New-Item -ItemType Directory -Force -Path $bDst, $sDst | Out-Null

        $raw  = [IO.File]::ReadAllBytes($src)
        [IO.File]::WriteAllBytes((Join-Path $bDst $name), $raw)
        $before = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash

        $text  = [IO.File]::ReadAllText($src)          # 自动按 BOM 解码
        $lines = $text -split "`r`n"
        $n0    = $lines.Count

        # 1) 注释掉 @dun01-@dun07 的 button 行（中韩各一套）
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '<button' -and $lines[$i] -match "keyword='@dun0[1-7]'" -and $lines[$i] -notmatch '^\s*//') {
                $lines[$i] = $lines[$i] -replace '^([ \t]*)', '$1//'
            }
        }
        # 2) kanna：上层「前往」按钮一并注释，避免点进空列表
        if ($name -eq 'kanna4.mint') {
            for ($i = 0; $i -lt $lines.Count; $i++) {
                if ($lines[$i] -match '<button' -and $lines[$i] -match "keyword='@battle'" -and $lines[$i] -notmatch '^\s*//') {
                    $lines[$i] = $lines[$i] -replace '^([ \t]*)', '$1//'
                }
            }
            $lines = $lines | ForEach-Object {
                $_ -replace [regex]::Escape('_desc += "可以为你指路哦.";'), '_desc += "这里暂时没有可前往的副本.";' `
                   -replace [regex]::Escape('_desc += "길 안내해드릴 수 있어요.";'), '_desc += "지금은 안내할 수 있는 곳이 없어요.";'
            }
        }

        $newText = $lines -join "`r`n"
        if ($lines.Count -ne $n0) { throw "$name 行数变化 $n0 -> $($lines.Count)" }
        if ((Get-Rel $newText) -ne 0) { throw "$name 仍有可见 @dun01-07 按钮" }

        $dstFile = Join-Path $sDst $name
        [IO.File]::WriteAllText($dstFile, $newText, $enc)
        $after = (Get-FileHash -LiteralPath $dstFile -Algorithm SHA256).Hash

        $rows += [pscustomobject]@{
            端 = $srv; 文件 = $name; 相对路径 = $rel
            改前SHA256 = $before; 改后SHA256 = $after
            改前字节 = (Get-Item -LiteralPath $src).Length; 改后字节 = (Get-Item -LiteralPath $dstFile).Length
            行数 = $n0
        }
        "{0,-20} {1,-14} {2} -> {3} 行{4}" -f $srv, $name, $before.Substring(0, 12), $after.Substring(0, 12), $n0
    }
}
$rows | Export-Csv -Path (Join-Path $work 'SHA256-改前改后.csv') -NoTypeInformation -Encoding UTF8
"---- CSV: $($rows.Count) 行 ----"
"---- 复核 ----"
foreach ($r in $rows) {
    $t = [IO.File]::ReadAllText((Join-Path $work "stage\$($r.端)\$($r.文件)"))
    $keep = ($t -split "`r`n" | Where-Object { $_ -match '<button' -and $_ -notmatch '^\s*//' } | Select-Object -Last 6 | ForEach-Object { $_.Trim() }) -join ' | '
    "$($r.端)/$($r.文件) 保留可见按钮: $keep"
}
