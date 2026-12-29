# G22-459 证据采集脚本（只读）
# 只读取 Production / Client 文件，不写入、不启停任何服务、不执行任何 BAT。
param([string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-459\evidence')

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$SRV  = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1'
$CLI  = 'D:\G22_CENTER\02_Client\Client'

function GetAsciiStrings([string]$p, [int]$min = 4) {
    $b = [IO.File]::ReadAllBytes($p)
    $r = New-Object System.Collections.Generic.List[string]
    $c = New-Object Text.StringBuilder
    foreach ($x in $b) {
        if ($x -ge 32 -and $x -lt 127) { [void]$c.Append([char]$x) }
        else { if ($c.Length -ge $min) { $r.Add($c.ToString()) }; [void]$c.Clear() }
    }
    if ($c.Length -ge $min) { $r.Add($c.ToString()) }
    $r
}

# UTF-16LE 宽串（服务端 CStringT<wchar_t> 字面量）
function GetWideStringsIndexed([string]$p, [int]$min = 3) {
    $b = [IO.File]::ReadAllBytes($p)
    $r = New-Object System.Collections.Generic.List[object]
    $c = New-Object Text.StringBuilder
    $st = 0
    for ($i = 0; $i -lt $b.Length - 1; $i += 2) {
        $lo = $b[$i]; $hi = $b[$i + 1]
        if ($hi -eq 0 -and $lo -ge 32 -and $lo -lt 127) {
            if ($c.Length -eq 0) { $st = $i }
            [void]$c.Append([char]$lo)
        } else {
            if ($c.Length -ge $min) { $r.Add([pscustomobject]@{ off = $st; s = $c.ToString() }) }
            [void]$c.Clear()
        }
    }
    if ($c.Length -ge $min) { $r.Add([pscustomobject]@{ off = $st; s = $c.ToString() }) }
    $r
}

function W([string]$f, [scriptblock]$body) { & $body | Out-File -LiteralPath (Join-Path $OutDir $f) -Encoding utf8 }

# ---------------- E01 环境与核心文件哈希 ----------------
W 'E01_env_and_hashes.txt' {
    "G22-459 E01 环境与核心文件哈希（只读采集）"
    "采集时间(本地): $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    "主机: $env:COMPUTERNAME  用户: $env:USERNAME"
    "PowerShell: $($PSVersionTable.PSVersion)"
    "OS: $([Environment]::OSVersion.VersionString)"
    ''
    '--- 核心文件 SHA256 / 字节数 / 修改时间 ---'
    $files = @(
        "$SRV\data\db\itemdb.xml",
        "$SRV\data\db\Skill\SkillInfo.xml",
        "$SRV\data\db\Skill\SkillLevelDescription.xml",
        "$SRV\StandardD64.dll",
        "$SRV\GameSystemD64.dll",
        "$SRV\SkillD64.dll",
        "$SRV\MintD64.dll",
        "$SRV\GameServer(x64).exe",
        "$CLI\Client.exe",
        "$CLI\data\local\xml\ItemDB.china.txt"
    )
    foreach ($f in $files) {
        if (Test-Path -LiteralPath $f) {
            $i = Get-Item -LiteralPath $f
            $h = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
            "{0}  {1,10}  {2}  {3}" -f $h, $i.Length, $i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), $f
        } else { "NOT_FOUND  $f" }
    }
    ''
    '--- GameServer64_ch1 顶层二进制清单（名称/字节数） ---'
    Get-ChildItem -LiteralPath $SRV -File | Where-Object { $_.Extension -in '.exe', '.dll', '.aes' } |
        Sort-Object Name | ForEach-Object { "{0,10}  {1}" -f $_.Length, $_.Name }
}

# ---------------- E02 itemdb 四件节点原文 ----------------
W 'E02_itemdb_nodes.txt' {
    "G22-459 E02 itemdb 四件目标节点原文（逐字节取自现役 itemdb.xml）"
    "来源: $SRV\data\db\itemdb.xml"
    ''
    $raw = [IO.File]::ReadAllText("$SRV\data\db\itemdb.xml", [Text.Encoding]::UTF8)
    "文件字符数: $($raw.Length)"
    "onuse= 出现次数: $([regex]::Matches($raw,'onuse=').Count)"
    "onuse_client= 出现次数: $([regex]::Matches($raw,'onuse_client=').Count)"
    ''
    foreach ($id in 85033, 85034, 85101, 63027) {
        "===== ID $id ====="
        $m = [regex]::Matches($raw, "(?s)<Mabi_Item ID=`"$id`".*?/>")
        "节点数: $($m.Count)"
        foreach ($x in $m) { $x.Value }
        ''
    }
    '--- prepareskill(数字) 参数分布（Top 20） ---'
    $pm = [regex]::Matches($raw, 'prepareskill\((\d+)\)')
    "总数: $($pm.Count)"
    $pm | ForEach-Object { $_.Groups[1].Value } | Group-Object | Sort-Object Count -Descending |
        Select-Object -First 20 | ForEach-Object { "{0,6}  prepareskill({1})" -f $_.Count, $_.Name }
}

# ---------------- E03 skill 50003 定义 ----------------
W 'E03_skill50003.txt' {
    "G22-459 E03 SkillID 50003 静态定义"
    "来源: $SRV\data\db\Skill\SkillInfo.xml"
    ''
    $si = [IO.File]::ReadAllText("$SRV\data\db\Skill\SkillInfo.xml", [Text.Encoding]::UTF8)
    "文件字符数: $($si.Length)"
    $mm = [regex]::Matches($si, '<Skill\s[^>]*SkillID="50003"[^>]*>')
    "SkillID=50003 匹配数: $($mm.Count)"
    foreach ($x in $mm) { $x.Value }
    ''
    '--- 50001..50003 对照（同为 SkillCategory=51 的隐藏技能） ---'
    foreach ($x in [regex]::Matches($si, '<Skill\s[^>]*SkillID="5000[123]"[^>]*>')) { $x.Value.Substring(0, [Math]::Min(260, $x.Value.Length)) }
    ''
    '--- SkillLevelDescription.xml 中 50003 相关 ---'
    $sl = [IO.File]::ReadAllText("$SRV\data\db\Skill\SkillLevelDescription.xml", [Text.Encoding]::UTF8)
    $hits = [regex]::Matches($sl, '(?s)<[^>]*SkillID="50003"[^>]*>.{0,200}')
    "命中数: $($hits.Count)"
    foreach ($x in $hits) { $x.Value }
    ''
    '--- 本地化: data/local/code/skill.china.txt 中 46/202 行 ---'
    $lc = "$SRV\data\local\code\skill.china.txt"
    foreach ($n in @('^46\s', '^202\s')) {
        $h = Select-String -LiteralPath $lc -Pattern $n -Encoding UTF8 | Select-Object -First 1
        if ($h) { "L$($h.LineNumber): $($h.Line)" } else { "$n NOT_FOUND" }
    }
}

# ---------------- E04 服务端 Category/属性令牌表 ----------------
W 'E04_servers_category_tokens.txt' {
    "G22-459 E04 服务端 StandardD64.dll 宽字串令牌表（Category/属性名）"
    "来源: $SRV\StandardD64.dll"
    ''
    $all = GetWideStringsIndexed "$SRV\StandardD64.dll"
    "宽串总数: $($all.Count)"
    ''
    '--- itemdb 文件路径令牌 ---'
    @($all | Where-Object { $_.s -like '*ItemDB.xml*' }) | ForEach-Object { "  off=$($_.off)  $($_.s)" }
    @($all | Where-Object { $_.s -like '*SkillInfo.xml*' }) | ForEach-Object { "  off=$($_.off)  $($_.s)" }
    ''
    function Slice($needle, $span) {
        $idx = @(); for ($i = 0; $i -lt $all.Count; $i++) { if ($all[$i].s -eq $needle) { $idx += $i } }
        "===== '$needle' 索引: $($idx -join ',') ====="
        foreach ($k in $idx) {
            $a = [Math]::Max(0, $k - $span); $b2 = [Math]::Min($all.Count - 1, $k + $span)
            for ($j = $a; $j -le $b2; $j++) {
                $mark = if ($j -eq $k) { '>>' } else { '  ' }
                "$mark [$j] off=$($all[$j].off)  $($all[$j].s)"
            }
            ''
        }
    }
    Slice 'WARP_SCROLL' 12
    Slice 'BEESWAX_WINGS' 8
    Slice 'DUNGEON_SELECT' 8
    Slice 'WRITELOG_USE' 6
    Slice 'NOTTRANSSERVER' 6
    Slice 'EXPIRING' 6
    Slice 'Mabi_Item' 6
    ''
    '--- 属性名令牌块 15830..15910（itemdb 属性名 -> struct 字段名） ---'
    for ($j = 15830; $j -le 15910; $j++) { "  [$j] $($all[$j].s)" }
    ''
    '--- Expire 相关消息令牌 ---'
    @($all | Where-Object { $_.s -match 'EXPIRE|EXPIRED' } | Select-Object -Unique -First 30) | ForEach-Object { "  $($_.s)" }
}

# ---------------- E05 服务端符号（RTTI） ----------------
W 'E05_server_symbols.txt' {
    "G22-459 E05 服务端二进制符号取证（MSVC RTTI 装饰名，ASCII 串）"
    ''
    $kw = @('ItemDescription', 'GetItemDescription', 'CheckFastStringID', 'IsItemExist',
        'OpenTravelerMemo', 'IsWarpScrollEnabled', 'OnWarpProcessRequest',
        'SetExpireTime', 'CalcDailyExpire', 'IsExpired', 'GetActionToPrepareSkill',
        'dwAttrActionFlag', 'Mabi_Item', 'EWarpErrorCode')
    foreach ($f in @('StandardD64.dll', 'GameSystemD64.dll', 'SkillD64.dll', 'ServerBaseD64.dll')) {
        $p = Join-Path $SRV $f
        if (-not (Test-Path -LiteralPath $p)) { "MISSING $f"; continue }
        $s = GetAsciiStrings $p
        "===== $f  ASCII 串数: $($s.Count) ====="
        foreach ($k in $kw) {
            $h = @($s | Where-Object { $_ -match [regex]::Escape($k) } | Select-Object -Unique)
            if ($h.Count -gt 0) { "  $k -> $($h.Count)" ; $h | Select-Object -First 6 | ForEach-Object { "      $_" } }
        }
        ''
    }
}

# ---------------- E06 客户端文本键 ----------------
W 'E06_client_text.txt' {
    "G22-459 E06 客户端文本表键值与描述全文"
    "来源: $CLI\data\local\xml\ItemDB.china.txt"
    ''
    $t = "$CLI\data\local\xml\ItemDB.china.txt"
    foreach ($k in 20464, 20465, 40312, 18977, 23131, 23132, 40316, 21650) {
        $hit = Select-String -LiteralPath $t -Pattern "^$k\s" -Encoding UTF8 | Select-Object -First 1
        if ($hit) { "  $k => L$($hit.LineNumber): $($hit.Line)" } else { "  $k => NOT_FOUND" }
    }
    ''
    '--- 470 包内同名文本表（458 已解码件复核，仅读取） ---'
    $dec = 'D:\G22_CENTER\07_Deploy\G22-458\evidence\E03_pack_itemdb_decoded.txt'
    if (Test-Path -LiteralPath $dec) {
        $h = (Get-FileHash -LiteralPath $dec -Algorithm SHA256).Hash
        $i = Get-Item -LiteralPath $dec
        "458 解码件: $h  $($i.Length)  $dec"
    } else { "458 解码件不存在（不影响本轮结论，420 包未重新解码）" }
}

# ---------------- E07 ASCII 反证：服务端无 ASCII 关键字 ----------------
W 'E07_ascii_negative.txt' {
    "G22-459 E07 反证：服务端二进制在 ASCII 串中 0 命中，在 UTF-16 宽串中命中"
    '（说明：服务器以 CStringT<wchar_t> 宽字符字面量比较 itemdb 属性名与 Category 令牌，故 ASCII 扫描 0 命中属预期，不能据此断言"服务端不识别"）'
    ''
    $kws = @('warp_scroll', 'beeswax', 'dungeon_select', 'Attr_ActionFlag', 'Mabi_Item', 'notTransServer', 'writelog_use')
    foreach ($f in @('StandardD64.dll', 'GameSystemD64.dll', 'SkillD64.dll')) {
        $p = Join-Path $SRV $f
        $a = GetAsciiStrings $p
        $w = GetWideStringsIndexed $p
        "===== $f (ASCII=$($a.Count), WIDE=$($w.Count)) ====="
        foreach ($k in $kws) {
            $na = @($a | Where-Object { $_ -match [regex]::Escape($k) }).Count
            $nw = @($w | Where-Object { $_.s -match [regex]::Escape($k) }).Count
            "  {0,-16} ASCII={1,-4} WIDE={2}" -f $k, $na, $nw
        }
        ''
    }
}

# ---------------- E08 客户端二进制可读性 ----------------
W 'E08_client_binary.txt' {
    "G22-459 E08 客户端二进制可读字符串统计（用于判定 P3 边界）"
    "来源: $CLI\Client.exe"
    ''
    $p = "$CLI\Client.exe"
    $a = GetAsciiStrings $p
    $w = GetWideStringsIndexed $p
    "ASCII 串数: $($a.Count)"
    "WIDE  串数: $($w.Count)"
    '--- WIDE 串全文（数量极少，全部列出） ---'
    $w | ForEach-Object { "  off=$($_.off)  $($_.s)" }
    ''
    '--- 关键字命中 ---'
    foreach ($k in @('warp_scroll', 'beeswax', 'dungeon_select', 'prepareskill', 'TownBack', 'Traveler')) {
        $na = @($a | Where-Object { $_ -match [regex]::Escape($k) }).Count
        $nw = @($w | Where-Object { $_.s -match [regex]::Escape($k) }).Count
        "  {0,-16} ASCII={1,-4} WIDE={2}" -f $k, $na, $nw
    }
    ''
    '结论口径: Client.exe 为加壳/加密分发件，无可读关键字，客户端侧分支一律记为 BLOCKED 或 NOT TESTED。'
}

# ---------------- E09 关联脚本引用 ----------------
W 'E09_script_refs.txt' {
    "G22-459 E09 服务端脚本/mint 中对 50003 与蜜蜡翅膀相关 ID 的引用（只读，限路径）"
    ''
    $paths = @("$SRV\data\script\Event\Skill", "$SRV\data\script\Zhengzong\enternpc")
    foreach ($d in $paths) {
        if (-not (Test-Path -LiteralPath $d)) { "MISSING $d"; continue }
        "===== $d ====="
        $files = Get-ChildItem -LiteralPath $d -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.mint', '.txt' }
        "文件数: $($files.Count)"
        foreach ($k in @('50003', '85033', '85034', '85101')) {
            $hit = @()
            foreach ($f in $files) {
                $c = Select-String -LiteralPath $f.FullName -Pattern $k -SimpleMatch -ErrorAction SilentlyContinue | Select-Object -First 3
                if ($c) { $hit += $c | ForEach-Object { "$($f.Name):L$($_.LineNumber): $($_.Line.Trim())" } }
            }
            "  $k -> $($hit.Count) 条"
            $hit | Select-Object -First 6 | ForEach-Object { "      $_" }
        }
        ''
    }
}

# ---------------- E10 townback 本地化消息（使用条件与期限校验） ----------------
W 'E10_townback_msgs.txt' {
    "G22-459 E10 townback（回城/传送使用手册）相关本地化消息"
    ''
    $cands = @(
        "$SRV\data\local\code\skill.china.txt",
        "$CLI\data\local\code\skill.china.txt",
        "$CLI\data\local\skill.china.txt"
    )
    foreach ($p in $cands) {
        if (-not (Test-Path -LiteralPath $p)) { "MISSING $p"; continue }
        $i = Get-Item -LiteralPath $p
        $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
        "===== $p  ($($i.Length) B, $h) ====="
        Select-String -LiteralPath $p -Pattern 'townback' -Encoding UTF8 |
            ForEach-Object { "  L$($_.LineNumber): $($_.Line)" }
        ''
    }
}

Get-ChildItem -LiteralPath $OutDir -File | Sort-Object Name | ForEach-Object { "{0,10}  {1}" -f $_.Length, $_.Name }
