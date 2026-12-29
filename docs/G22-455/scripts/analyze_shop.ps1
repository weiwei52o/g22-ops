# G22-455 / analyze_shop.ps1
# 只读：解析 shangdian.mint（源）与 youyou.mint（现役）的 AddItemEx，做商品核对与 itemdb 名称键核查。
# 不写生产目录，只写交付目录 evidence\。
param(
    [string]$Prod = 'D:\G22_CENTER\01_Server\Production',
    [string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-455\evidence'
)
$ErrorActionPreference = 'Stop'

$srcPath = Join-Path $Prod 'GameServer64_ch1\data\script\Zhengzong\shangdian.mint'
$dstPath = Join-Path $Prod 'GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$itemdbPath = Join-Path $Prod 'GameServer64_ch1\data\db\itemdb.xml'
$cnPath = Join-Path $Prod '_master\updates\data\local\xml\ItemDB.china.txt'

foreach ($p in @($srcPath, $dstPath, $itemdbPath, $cnPath)) {
    if (-not (Test-Path -LiteralPath $p)) { throw "缺少输入文件: $p" }
}

function Read-MintLines([string]$path) {
    # mint 为 UTF-16LE + BOM、CRLF
    $t = [IO.File]::ReadAllText($path, [Text.Encoding]::Unicode)
    return , ($t -split "`r`n")
}

function Parse-AddItemEx([string]$path, [string]$tag) {
    $lines = Read-MintLines $path
    $rows = New-Object System.Collections.Generic.List[object]
    $curTab = ''
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        $mTab = [regex]::Match($line, 'tabname\s*=\s*"([^"]+)"')
        if ($mTab.Success) { $curTab = $mTab.Groups[1].Value }

        $m = [regex]::Match($line, '(npcshop|player)\.AddItemEx\s*\(\s*([^,]+),\s*`([^`]*)`')
        if (-not $m.Success) { continue }

        $caller = $m.Groups[1].Value
        $argTab = $m.Groups[2].Value.Trim()
        $payload = $m.Groups[3].Value
        $mId = [regex]::Match($payload, 'id:(\d+)')
        $mCnt = [regex]::Match($payload, 'count:(\d+)')
        $mPrice = [regex]::Match($payload, 'price:(\d+)')
        $trim = $line.TrimStart()
        $isComment = $trim.StartsWith('//')
        $comment = ''
        $idx = $line.IndexOf('//')
        if ($idx -ge 0) { $comment = $line.Substring($idx + 2).Trim() }

        $rows.Add([pscustomobject]@{
            File        = $tag
            Line        = $i + 1
            Caller      = $caller
            Tab         = $(if ($argTab -eq 'tabname') { $curTab } else { $argTab })
            ItemId      = $(if ($mId.Success) { [int]$mId.Groups[1].Value } else { $null })
            Count       = $(if ($mCnt.Success) { [int]$mCnt.Groups[1].Value } else { $null })
            Price       = $(if ($mPrice.Success) { [long]$mPrice.Groups[1].Value } else { $null })
            Active      = (-not $isComment)
            Comment     = $comment
        })
    }
    return , $rows
}

$srcRows = Parse-AddItemEx $srcPath 'shangdian'
$dstRows = Parse-AddItemEx $dstPath 'youyou'

# 源脚本里的 player.AddItemEx 不在商店口径内，单独登记
$srcShop = @($srcRows | Where-Object { $_.Caller -eq 'npcshop' })
$srcOther = @($srcRows | Where-Object { $_.Caller -ne 'npcshop' })
$dstShop = @($dstRows | Where-Object { $_.Caller -eq 'npcshop' })

$srcShop | Export-Csv -LiteralPath (Join-Path $OutDir 'E02_source_additemex.csv') -NoTypeInformation -Encoding utf8
$dstShop | Export-Csv -LiteralPath (Join-Path $OutDir 'E03_current_additemex.csv') -NoTypeInformation -Encoding utf8

# 收集需要的 item id
$allIds = New-Object System.Collections.Generic.HashSet[int]
foreach ($r in @($srcShop + $dstShop)) { if ($null -ne $r.ItemId) { [void]$allIds.Add($r.ItemId) } }

# itemdb.xml 一遍扫描取名称键
$dbInfo = @{}
$dupIds = @{}
foreach ($line in [IO.File]::ReadLines($itemdbPath, [Text.Encoding]::UTF8)) {
    if ($line.IndexOf('<Mabi_Item') -lt 0) { continue }
    $mId = [regex]::Match($line, '<Mabi_Item ID="(\d+)"')
    if (-not $mId.Success) { continue }
    $id = [int]$mId.Groups[1].Value
    if (-not $allIds.Contains($id)) { continue }
    $mKey = [regex]::Match($line, 'Text_Name1="_LT\[([^\]]+)\]"')
    $mName0 = [regex]::Match($line, 'Text_Name0="([^"]*)"')
    $mBuy = [regex]::Match($line, 'Price_Buy="(-?\d+)"')
    if ($dbInfo.ContainsKey($id)) { $dupIds[$id] = 1 + $(if ($dupIds.ContainsKey($id)) { $dupIds[$id] } else { 1 }) ; continue }
    $dbInfo[$id] = [pscustomobject]@{
        ItemId   = $id
        NameKey  = $(if ($mKey.Success) { $mKey.Groups[1].Value } else { '' })
        Name0    = $(if ($mName0.Success) { $mName0.Groups[1].Value } else { '' })
        PriceBuy = $(if ($mBuy.Success) { [long]$mBuy.Groups[1].Value } else { $null })
        DupCount = 1
    }
}
foreach ($k in $dupIds.Keys) { if ($dbInfo.ContainsKey($k)) { $dbInfo[$k].DupCount = $dupIds[$k] } }

# 中文语言表：key(数字) -> 名称
$needKeys = New-Object System.Collections.Generic.HashSet[string]
foreach ($v in $dbInfo.Values) {
    if ($v.NameKey -match '^xml\.itemdb\.(\d+)$') { [void]$needKeys.Add($Matches[1]) }
}
$cnMap = @{}
foreach ($line in [IO.File]::ReadLines($cnPath, [Text.Encoding]::UTF8)) {
    $i = $line.IndexOf("`t")
    if ($i -le 0) { continue }
    $k = $line.Substring(0, $i)
    if ($needKeys.Contains($k)) { $cnMap[$k] = $line.Substring($i + 1) }
}

function Resolve-Name([int]$id) {
    if (-not $dbInfo.ContainsKey($id)) { return '[ID_IN_ITEMDB_MISSING]' }
    $v = $dbInfo[$id]
    if ($v.NameKey -match '^xml\.itemdb\.(\d+)$') {
        $k = $Matches[1]
        if ($cnMap.ContainsKey($k) -and $cnMap[$k].Trim().Length -gt 0) { return $cnMap[$k].Trim() }
        return "[KEY_NO_CN:$k]"
    }
    if ($v.NameKey -eq '') { return '[NO_TEXT_NAME1]' }
    return "[KEY_OTHER:$($v.NameKey)]"
}

# 名称键核查表
$keyRows = foreach ($id in ($allIds | Sort-Object)) {
    $v = $(if ($dbInfo.ContainsKey($id)) { $dbInfo[$id] } else { $null })
    [pscustomobject]@{
        ItemId      = $id
        InItemDB    = [bool]($null -ne $v)
        TextName1   = $(if ($v) { $v.NameKey } else { '' })
        TextName0   = $(if ($v) { $v.Name0 } else { '' })
        CName       = Resolve-Name $id
        PriceBuy    = $(if ($v) { $v.PriceBuy } else { $null })
        ItemdbDup   = $(if ($v) { $v.DupCount } else { 0 })
    }
}
$keyRows | Sort-Object ItemId | Export-Csv -LiteralPath (Join-Path $OutDir 'E05_itemdb_namekey.csv') -NoTypeInformation -Encoding utf8

# 源 -> 现役 对账（按 id 聚合）
$srcAgg = @{}
foreach ($r in $srcShop) { $srcAgg[$r.ItemId] = @($srcAgg[$r.ItemId]) + @($r) }
$dstAgg = @{}
foreach ($r in $dstShop) { $dstAgg[$r.ItemId] = @($dstAgg[$r.ItemId]) + @($r) }

$allShopIds = @(($srcAgg.Keys + $dstAgg.Keys) | Sort-Object -Unique)
$recon = foreach ($id in $allShopIds) {
    $s = $srcAgg[$id]
    $d = $dstAgg[$id]
    $sActive = @($s | Where-Object { $_.Active })
    $dActive = @($d | Where-Object { $_.Active })
    $status = ''
    if ($sActive.Count -gt 0 -and $dActive.Count -eq 0) { $status = 'MISSING_IN_SHOP' }
    elseif ($sActive.Count -eq 0 -and $dActive.Count -gt 0) { $status = 'ONLY_IN_SHOP' }
    elseif ($sActive.Count -eq 0 -and $dActive.Count -eq 0) { $status = 'COMMENTED_BOTH' }
    else {
        $sc = ($sActive | Select-Object -First 1).Count
        $sp = ($sActive | Select-Object -First 1).Price
        $dc = ($dActive | Select-Object -First 1).Count
        $dp = ($dActive | Select-Object -First 1).Price
        if ($sc -ne $dc) { $status = 'COUNT_DIFF' }
        elseif ($sp -ne $dp) { $status = 'PRICE_DIFF' }
        else { $status = 'MATCH' }
    }
    $sTab = ($s | Select-Object -First 1).Tab
    $dTab = ($d | Select-Object -First 1).Tab
    [pscustomobject]@{
        ItemId       = $id
        CName        = Resolve-Name $id
        SrcTab       = $sTab
        SrcCount     = $(if ($sActive.Count) { ($sActive | Select-Object -First 1).Count } else { $null })
        SrcPrice     = $(if ($sActive.Count) { ($sActive | Select-Object -First 1).Price } else { $null })
        SrcActive    = $sActive.Count
        SrcLines     = (($s | ForEach-Object { $_.Line }) -join ';')
        SrcCommented = (@($s | Where-Object { -not $_.Active }) | Measure-Object).Count
        ShopTab      = $dTab
        ShopCount    = $(if ($dActive.Count) { ($dActive | Select-Object -First 1).Count } else { $null })
        ShopPrice    = $(if ($dActive.Count) { ($dActive | Select-Object -First 1).Price } else { $null })
        ShopActive   = $dActive.Count
        ShopLines    = (($d | ForEach-Object { $_.Line }) -join ';')
        Status       = $status
    }
}
$recon | Sort-Object SrcTab, ItemId | Export-Csv -LiteralPath (Join-Path $OutDir 'E04_item_reconcile.csv') -NoTypeInformation -Encoding utf8

# 汇总
$srcActiveCount = (@($srcShop | Where-Object { $_.Active }) | Measure-Object).Count
$dstActiveCount = (@($dstShop | Where-Object { $_.Active }) | Measure-Object).Count
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('G22-455 商店脚本静态核对汇总')
$lines.Add('生成时间: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$lines.Add('')
$lines.Add('[源脚本 shangdian.mint] ' + $srcPath)
$lines.Add('  npcshop.AddItemEx 行数 = ' + $srcShop.Count + ' ; 生效 = ' + $srcActiveCount + ' ; 注释 = ' + ($srcShop.Count - $srcActiveCount))
foreach ($g in ($srcShop | Group-Object Tab | Sort-Object Name)) {
    $a = (@($g.Group | Where-Object { $_.Active }) | Measure-Object).Count
    $lines.Add('  tab ' + $g.Name + ' : 行=' + $g.Count + ' 生效=' + $a)
}
$lines.Add('  非 npcshop 调用(player.*) = ' + $srcOther.Count + ' 行: ' + (($srcOther | ForEach-Object { $_.Line }) -join ','))
$lines.Add('')
$lines.Add('[现役 youyou.mint] ' + $dstPath)
$lines.Add('  npcshop.AddItemEx 行数 = ' + $dstShop.Count + ' ; 生效 = ' + $dstActiveCount)
foreach ($g in ($dstShop | Group-Object Tab | Sort-Object Name)) {
    $a = (@($g.Group | Where-Object { $_.Active }) | Measure-Object).Count
    $lines.Add('  tab ' + $g.Name + ' : 行=' + $g.Count + ' 生效=' + $a)
}
$lines.Add('')
$lines.Add('[对账状态统计]')
foreach ($g in ($recon | Group-Object Status | Sort-Object Name)) { $lines.Add('  ' + $g.Name + ' = ' + $g.Count) }
$lines.Add('')
$lines.Add('[非 MATCH 明细]')
foreach ($r in ($recon | Where-Object { $_.Status -ne 'MATCH' } | Sort-Object ItemId)) {
    $lines.Add('  ' + $r.ItemId + ' | ' + $r.CName + ' | ' + $r.Status + ' | srcTab=' + $r.SrcTab + ' src=' + $r.SrcCount + 'x@' + $r.SrcPrice + ' | shopTab=' + $r.ShopTab + ' shop=' + $r.ShopCount + 'x@' + $r.ShopPrice)
}
$lines.Add('')
$lines.Add('[名称解析风险项]')
foreach ($k in ($keyRows | Where-Object { $_.CName.StartsWith('[') } | Sort-Object ItemId)) {
    $lines.Add('  ' + $k.ItemId + ' | key=' + $k.TextName1 + ' | name0=' + $k.TextName0 + ' | ' + $k.CName)
}
$lines | Set-Content -LiteralPath (Join-Path $OutDir 'E06_shop_summary.txt') -Encoding utf8

Write-Output ('src_npcshop_lines=' + $srcShop.Count + ' active=' + $srcActiveCount)
Write-Output ('dst_npcshop_lines=' + $dstShop.Count + ' active=' + $dstActiveCount)
Write-Output ('reconcile_status: ' + (($recon | Group-Object Status | ForEach-Object { $_.Name + '=' + $_.Count }) -join ' '))
