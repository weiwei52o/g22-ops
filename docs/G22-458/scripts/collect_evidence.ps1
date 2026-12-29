# G22-458 / collect_evidence.ps1  (脚本 1/3：证据采集)
# 只读采集 G22-458 全部 12 件证据（E01–E12）。不写 Production、不启停服务、不跑 BAT、不改 pack。
# 用法：pwsh -NoProfile -File collect_evidence.ps1 [-OutDir <目录>]
param(
    [string]$OutDir = 'D:\G22_CENTER\07_Deploy\G22-458\evidence'
)

$ErrorActionPreference = 'Stop'
$Root   = 'D:\G22_CENTER'
$Prod   = Join-Path $Root '01_Server\Production'
$Client = Join-Path $Root '02_Client\Client'
$Ch1ItemDb = Join-Path $Prod 'GameServer64_ch1\data\db\itemdb.xml'
$LooseTxt  = Join-Path $Client 'data\local\xml\ItemDB.china.txt'
$Ch1Youyou = Join-Path $Prod 'GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$Ch1Shangdian = Join-Path $Prod 'GameServer64_ch1\data\script\Zhengzong\shangdian.mint'

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function W([string]$name, [string[]]$lines) {
    $p = Join-Path $OutDir $name
    $txt = ($lines -join "`r`n") + "`r`n"
    [IO.File]::WriteAllText($p, $txt, (New-Object Text.UTF8Encoding($false)))
    "WROTE = $p  (" + $txt.Length + " chars)"
}
function SH([string]$p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
function BOM([string]$p) {
    $b = [IO.File]::ReadAllBytes($p)
    if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { 'UTF-16LE+BOM' }
    elseif ($b.Length -ge 2 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB) { 'UTF-8+BOM' }
    else { 'no-BOM' }
}
# 按 BOM 判定读取文本（只读，不写回）
function ReadText([string]$p) {
    $b = [IO.File]::ReadAllBytes($p)
    if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b) }
    if ($b.Length -ge 2 -and $b[0] -eq 0xFE -and $b[1] -eq 0xFF) { return [Text.Encoding]::BigEndianUnicode.GetString($b) }
    return [Text.Encoding]::UTF8.GetString($b)
}
# 只读扫描 pack 头部索引，返回指定条目名的索引元数据（不写入、不修改）
function Get-PackEntries([string]$Pack, [string]$Needle) {
    $fi = Get-Item -LiteralPath $Pack
    $res = [ordered]@{ Pack=$fi.FullName; Size=$fi.Length; MTime=$fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'); Needle=$Needle; Magic=''; LSUM=0; LH=0; DSIZE=0; DataStart=0; Hits=@(); Result='' }
    $fs = [IO.File]::Open($Pack, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try {
        $br = New-Object IO.BinaryReader($fs)
        $fs.Position = 0
        $res.Magic = [Text.Encoding]::ASCII.GetString($br.ReadBytes(4))
        $fs.Position = 512
        $lsum = $br.ReadUInt32(); $lh = $br.ReadUInt32(); $blank = $br.ReadUInt32(); $dsize = $br.ReadUInt32()
        $res.LSUM = $lsum; $res.LH = $lh; $res.DSIZE = $dsize
        $dataStart = 544 + $lh
        $res.DataStart = $dataStart
        $fs.Position = 512
        $hdr = $br.ReadBytes([int]$lh)
        $hdrText = [Text.Encoding]::Latin1.GetString($hdr)
        $occ = @(); $pos = 0
        while ($true) {
            $i = $hdrText.IndexOf($Needle, $pos, [StringComparison]::OrdinalIgnoreCase)
            if ($i -lt 0) { break }
            $occ += $i; $pos = $i + 1
        }
        $rows = @()
        foreach ($i in $occ) {
            $nul = [Array]::IndexOf($hdr, [byte]0, $i)
            if ($nul -lt 0) { continue }
            $name = [Text.Encoding]::Latin1.GetString($hdr, $i, $nul - $i)
            $flag = $hdr[$i - 1]
            for ($q = $nul; $q -lt [Math]::Min($nul + 96, $hdr.Length - 24); $q++) {
                $gapOk = $true
                for ($k = $nul; $k -lt $q; $k++) { if ($hdr[$k] -ne 0) { $gapOk = $false; break } }
                if (-not $gapOk) { continue }
                $sd = [BitConverter]::ToUInt32($hdr, $q)
                $zr = [BitConverter]::ToUInt32($hdr, $q + 4)
                $off = [BitConverter]::ToUInt32($hdr, $q + 8)
                $csz = [BitConverter]::ToUInt32($hdr, $q + 12)
                $usz = [BitConverter]::ToUInt32($hdr, $q + 16)
                $isc = [BitConverter]::ToUInt32($hdr, $q + 20)
                if ($zr -ne 0) { continue }
                if ($isc -ne 0 -and $isc -ne 1) { continue }
                if (-not ($csz -gt 0 -and $csz -le $usz -and $usz -le 536870912)) { continue }
                if (($off + $csz) -gt $dsize) { continue }
                $rows += [pscustomobject]@{ Name=$name; Flag=$flag; Seed=$sd; Off=$off; CS=$csz; US=$usz; ISC=$isc; InfoOffset=$q; Abs=($dataStart + [int64]$off) }
                break
            }
        }
        $res.Hits = $rows
        $res.Result = if ($rows.Count -eq 0) { 'NOT_FOUND' } else { "FOUND ({0})" -f $rows.Count }
    } finally {
        try { $br.Dispose() } catch {}
        $fs.Dispose()
    }
    return $res
}
function Format-PackScan($r) {
    $o = @()
    $o += "PACK = $($r.Pack)"
    $o += "PACK_SIZE = $($r.Size)"
    $o += "PACK_MTIME = $($r.MTime)"
    $o += "NEEDLE = $($r.Needle)"
    $o += "MAGIC = $($r.Magic)"
    $o += "LSUM=$($r.LSUM) LH=$($r.LH) DSIZE=$($r.DSIZE) DATA_START=$($r.DataStart)"
    $o += "HEADER_OCCURRENCES = " + @($r.Hits).Count
    $o += "=== 条目匹配结果 ==="
    if (@($r.Hits).Count -eq 0) {
        $o += "RESULT = NOT_FOUND"
    } else {
        foreach ($h in $r.Hits) {
            $o += "ENTRY = $($h.Name)"
            $o += ("  FLAG=0x{0:X2} SEED={1} OFF={2} CS={3} US={4} ISC={5} INFO@{6} ABS={7}" -f $h.Flag,$h.Seed,$h.Off,$h.CS,$h.US,$h.ISC,$h.InfoOffset,$h.Abs)
        }
        $o += "RESULT = " + $r.Result
    }
    return $o
}

# ---------------- 公共解析：itemdb → ID 字典 ----------------
function Parse-ItemDb([string]$path) {
    $t = ReadText $path
    $map = @{}
    foreach ($m in [regex]::Matches($t, '<Mabi_Item ID="(\d+)"(.*?)/>')) {
        $map[$m.Groups[1].Value] = $m.Groups[2].Value
    }
    return $map
}
function Get-Field([string]$body, [string]$name) {
    $m = [regex]::Match($body, [regex]::Escape($name) + '="([^"]*)"')
    if ($m.Success) { return $m.Groups[1].Value } else { return '' }
}

# ---------------- E01 环境与基线 ----------------
$e01 = @()
$e01 += "G22-458 E01 环境与基线"
$e01 += "COLLECT_TIME   = " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
$e01 += "HOST           = " + $env:COMPUTERNAME + "  USER=" + $env:USERNAME
$e01 += "PS_VERSION     = " + $PSVersionTable.PSVersion.ToString()
$e01 += "PWD_PROD       = $Prod  EXISTS=" + (Test-Path -LiteralPath $Prod)
$e01 += "PWD_CLIENT     = $Client  EXISTS=" + (Test-Path -LiteralPath $Client)
$git = 'C:\Program Files\Git\cmd\git.exe'; $repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$e01 += "GIT_EXE        = $git  EXISTS=" + (Test-Path -LiteralPath $git)
if (Test-Path -LiteralPath $repo) {
    $e01 += "REPO           = $repo"
    $e01 += "GIT_HEAD       = " + (& $git -C $repo rev-parse HEAD)
    $e01 += "GIT_TAG_457    = " + (& $git -C $repo rev-parse 'g22-457-final^{commit}')
    $e01 += "GIT_STATUS     ="
    foreach ($l in @(& $git -C $repo status --porcelain)) { $e01 += "  " + $l }
}
$e01 += "ITEMDB_FILES   = " + (@(Get-ChildItem -LiteralPath $Prod -Recurse -Filter 'itemdb.xml' -File -ErrorAction SilentlyContinue)).Count
$e01 += "CLIENT_PACKS   ="
foreach ($pk in @(Get-ChildItem -LiteralPath $Client -Recurse -Filter '*.pack' -File -ErrorAction SilentlyContinue)) {
    $e01 += ("  " + $pk.FullName.Substring($Client.Length + 1) + "  " + $pk.Length + "  " + $pk.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
}
W 'E01_environment.txt' $e01

# ---------------- 候选 ID 与名称键 ----------------
$candIds = @('63027','63038','63042','63072','63081','63294','63494','85025','85026','85033','85034','85101','85533','85534','85589','85597','85627','90600','95067')
# 文本表字典（键 → 文本）
$txtDict = @{}
$txtLines = (ReadText $LooseTxt) -split "`r?`n"
for ($i = 0; $i -lt $txtLines.Count; $i++) {
    $m = [regex]::Match($txtLines[$i], '^(\d+)\t(.*)$')
    if ($m.Success) { $txtDict[$m.Groups[1].Value] = $m.Groups[2].Value }
}

# ---------------- E02 全部 itemdb 版本的 beeswax 家族盘查 ----------------
$e02 = @()
$e02 += "G22-458 E02 全 itemdb 版本 × beeswax 家族盘查（只读）"
$e02 += "扫描判据：category 含 warp_scroll/beeswax_wings 或 warp_scroll/dungeon_select，或 Text_Name0 含 Beeswax"
$e02 += ""
$dbFiles = @(Get-ChildItem -LiteralPath $Prod -Recurse -Filter 'itemdb.xml' -File -ErrorAction SilentlyContinue | Sort-Object FullName)
$e02 += ("itemdb 文件数 = " + $dbFiles.Count)
$perDbIds = @{}
foreach ($f in $dbFiles) {
    $map = Parse-ItemDb $f.FullName
    $ids = @()
    foreach ($k in $map.Keys) {
        $b = $map[$k]
        if ($b -match 'beeswax_wings' -or ($b -match 'dungeon_select' -and $b -match 'beeswax') -or (Get-Field $b 'Text_Name0') -match 'Beeswax') { $ids += [int]$k }
    }
    $ids = @($ids | Sort-Object)
    $perDbIds[$f.FullName] = $ids
    $e02 += ("DB = " + $f.FullName.Substring($Prod.Length + 1))
    $e02 += ("  SIZE = " + $f.Length + "   SHA256 = " + (SH $f.FullName))
    $e02 += ("  ITEM_TOTAL = " + $map.Count)
    $e02 += ("  BEESWAX_COUNT = " + $ids.Count)
    $e02 += ("  BEESWAX_IDS = " + ($ids -join ', '))
}
# 一致性：以 ch1 为基准
$baseIds = $perDbIds[$Ch1ItemDb]
$e02 += ""
$e02 += "=== 与 ch1 基准比对（基准 = " + ($baseIds -join ',') + "）==="
foreach ($k in $perDbIds.Keys) {
    $d = @(Compare-Object -ReferenceObject $baseIds -DifferenceObject $perDbIds[$k])
    if ($d.Count -eq 0) { $e02 += ("SAME  " + $k.Substring($Prod.Length + 1)) }
    else {
        foreach ($x in $d) { $e02 += ("DIFF  " + $k.Substring($Prod.Length + 1) + "  " + $x.SideIndicator + " " + $x.InputObject) }
    }
}
# 全库范围：是否还有别的 itemdb 名称出现 Beefwax 变体（英文大小写）
$e02 += ""
$e02 += "=== 全 itemdb 文本级计数（ch1）==="
$ch1Text = ReadText $Ch1ItemDb
foreach ($kw in @('Beeswax','beeswax_wings','dungeon_select','Waxen','waxen','蜜蜡','蜂蜡')) {
    $e02 += ("KW = " + $kw + "  COUNT = " + ([regex]::Matches($ch1Text, [regex]::Escape($kw))).Count)
}
W 'E02_itemdb_inventory.txt' $e02

# ---------------- E03 候选节点原文（ch1） ----------------
$ch1Map = Parse-ItemDb $Ch1ItemDb
$e03 = @()
$e03 += "G22-458 E03 候选节点原文（来源 " + $Ch1ItemDb + "）"
$e03 += "文件 SHA256 = " + (SH $Ch1ItemDb) + "  SIZE = " + (Get-Item -LiteralPath $Ch1ItemDb).Length
$e03 += ""
foreach ($id in $candIds) {
    $e03 += "===== ID = $id ====="
    if (-not $ch1Map.ContainsKey($id)) { $e03 += "  NOT FOUND in ch1 itemdb"; continue }
    $b = $ch1Map[$id]
    $nk = Get-Field $b 'Text_Name1'
    $key = [regex]::Match($nk, 'xml\.itemdb\.([^\]"]+)\]').Groups[1].Value
    $cn = if ($txtDict.ContainsKey($key)) { $txtDict[$key] } else { '<无中文文本>' }
    $e03 += ("  Text_Name0 = " + (Get-Field $b 'Text_Name0'))
    $e03 += ("  Text_Name1 = $nk   (键=$key → 中文=$cn)")
    $e03 += ("  Text_Desc1 = " + (Get-Field $b 'Text_Desc1'))
    $e03 += ("  Category   = " + (Get-Field $b 'Category'))
    $e03 += ("  Price_Buy  = " + (Get-Field $b 'Price_Buy') + "   Price_Sell = " + (Get-Field $b 'Price_Sell'))
    $e03 += ("  Bundle_Type= " + (Get-Field $b 'Bundle_Type') + "   Bundle_Max = " + (Get-Field $b 'Bundle_Max'))
    $e03 += ("  Attr_Type  = " + (Get-Field $b 'Attr_Type') + "   Attr_ActionFlag = " + (Get-Field $b 'Attr_ActionFlag') + "   Attr_Grade = " + (Get-Field $b 'Attr_Grade'))
    $e03 += ("  XML        = " + (Get-Field $b 'XML'))
    $e03 += ("  InvImage   = " + (Get-Field $b 'File_InvImage') + "   FieldMesh = " + (Get-Field $b 'File_FieldMesh'))
    $e03 += ("  Inv        = " + (Get-Field $b 'Inv_XSize') + "x" + (Get-Field $b 'Inv_YSize'))
    $e03 += "  RAW_NODE   ="
    $e03 += "  <Mabi_Item ID=`"$id`"$b/>"
    $e03 += ""
}
W 'E03_candidates_ch1.txt' $e03

# ---------------- E04 文本表名称/描述 ----------------
$e04 = @()
$e04 += "G22-458 E04 客户端文本表（" + $LooseTxt + "）"
$e04 += "SIZE = " + (Get-Item -LiteralPath $LooseTxt).Length + "  ENCODING = " + (BOM $LooseTxt) + "  SHA256 = " + (SH $LooseTxt)
$e04 += "文本行总数 = " + $txtLines.Count + "  解析键数 = " + $txtDict.Count
$e04 += ""
$e04 += "=== 一、候选名称键 ==="
$nameKeys = @('18977','18988','18992','19022','19031','50871','60762','20456','20457','20464','20465','40312','26622','26623','35655','35923','38397')
foreach ($k in $nameKeys) { $e04 += ("$k`t" + $(if ($txtDict.ContainsKey($k)) { $txtDict[$k] } else { '<NOT FOUND>' })) }
$e04 += ""
$e04 += "=== 二、候选描述键 ==="
$descKeys = @('21650','21661','21665','21695','21704','50872','60763','23123','23124','23131','23132','40316','26673','26674','35659','35933','38400')
foreach ($k in $descKeys) { $e04 += ("$k`t" + $(if ($txtDict.ContainsKey($k)) { $txtDict[$k] } else { '<NOT FOUND>' })) }
$e04 += ""
$e04 += "=== 三、文本表中的全部「蜜蜡/蜂蜡」名称行（含历史键）==="
$e04 += "说明：以中文名精确匹配「蜜蜡」，同时列出「翅膀」中含蜜蜡/蜂蜡的行"
$cnt = 0
for ($i = 0; $i -lt $txtLines.Count; $i++) {
    if ($txtLines[$i] -match '蜜蜡|蜂蜡') {
        $e04 += ("L" + ($i + 1) + "`t" + $txtLines[$i])
        $cnt++
    }
}
$e04 += "命中行数 = $cnt"
$e04 += ""
$e04 += "=== 四、数字键 1164（历史「蜜蜡翅膀」键）是否被任何 itemdb 引用 ==="
$e04 += "ch1 itemdb 中 'xml.itemdb.1164]' 出现次数 = " + ([regex]::Matches($ch1Text, 'xml\.itemdb\.1164\]')).Count
$e04 += "文本 1164 = " + $txtDict['1164']
W 'E04_name_texts.txt' $e04

# ---------------- E05 470_SQ.pack 内文本表（只读索引 + 复用 456 探针解码） ----------------
$e05 = @()
$e05 += "G22-458 E05 470_SQ.pack 内 local\xml\ItemDB.china.txt 只读索引"
$pack470 = Join-Path $Client 'package\470_SQ.pack'
if (-not (Test-Path -LiteralPath $pack470)) { $pack470 = (Get-ChildItem -LiteralPath $Client -Recurse -Filter '470_SQ.pack' -File | Select-Object -First 1).FullName }
$e05 += (Format-PackScan (Get-PackEntries $pack470 'local\xml\ItemDB.china.txt'))
$e05 += ""
$e05 += "=== 关键键值抽样对照（包内解码件由 456 探针 pack_probe.ps1 生成，只读）==="
$probe470 = Join-Path $Root '07_Deploy\G22-456\scripts\pack_probe.ps1'
$e05 += "PROBE_SCRIPT = $probe470  EXISTS=" + (Test-Path -LiteralPath $probe470)
$decoded = Join-Path $Root '07_Deploy\G22-456\evidence\E03_pack_itemdb_decoded.txt'
$e05 += "DECODED_REF  = $decoded  EXISTS=" + (Test-Path -LiteralPath $decoded)
if (Test-Path -LiteralPath $decoded) {
    $e05 += "DECODED_SIZE = " + (Get-Item -LiteralPath $decoded).Length + "  SHA256 = " + (SH $decoded)
    $dt = ReadText $decoded
    foreach ($k in @('18977','19022','40312','35655','50871','60762','20456','20464','26622')) {
        $m = [regex]::Match($dt, '(?m)^' + $k + "\t(.*)$")
        $e05 += ("KEY $k`t" + $(if ($m.Success) { $m.Groups[1].Value } else { '<NOT FOUND>' }))
    }
    $e05 += "包内解码件键行数与松散表对照：松散表=" + $txtDict.Count
}
W 'E05_pack470_probe.txt' $e05

# ---------------- E06 图标/模型资源存在性（只读包头索引） ----------------
function Get-PackFullName([string]$Pack, [string]$Needle) {
    $fs = [IO.File]::Open($Pack, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try {
        $br = New-Object IO.BinaryReader($fs)
        $fs.Position = 512
        $lsum = $br.ReadUInt32(); $lh = $br.ReadUInt32(); $blank = $br.ReadUInt32(); $dsize = $br.ReadUInt32()
        $hdr = $br.ReadBytes([int]$lh)
        $ht = [Text.Encoding]::Latin1.GetString($hdr)
        $pos = 0; $names = @()
        while ($true) {
            $i = $ht.IndexOf($Needle, $pos, [StringComparison]::OrdinalIgnoreCase)
            if ($i -lt 0) { break }
            $start = $i
            while ($start -gt 0 -and $hdr[$start - 1] -ge 32 -and $hdr[$start - 1] -lt 127 -and ($i - $start) -lt 260) { $start-- }
            $nul = [Array]::IndexOf($hdr, [byte]0, $i)
            if ($nul -gt $start) { $names += [Text.Encoding]::Latin1.GetString($hdr, $start, $nul - $start) }
            $pos = $i + 1
        }
        return @($names | Select-Object -Unique)
    } finally { $fs.Dispose() }
}
$e06 = @()
$e06 += "G22-458 E06 候选图标与地面模型资源存在性（只读包头索引，不解包、不改包）"
$e06 += "说明：按子串回溯完整条目名（条目名在包头为 Latin1 明文）"
$e06 += ""
$targets = @(
    @{Needle='item_goddess_wing'; Why='普通蜜蜡翅膀 InvImage=item_goddess_wing_2 / FieldMesh=item_goddess_wing'},
    @{Needle='item_dungeon_wing'; Why='地下城蜜蜡翅膀 InvImage=item_dungeon_wing / FieldMesh=item_dungeon_wing_i'}
)
$packs = @(
    @{Path=(Join-Path $Client 'package\gfx1_SQ.pack'); Label='gfx1(模型)'},
    @{Path=(Join-Path $Client 'package\gfx2_SQ.pack'); Label='gfx2(图片)'},
    @{Path=(Join-Path $Client 'package\material1_SQ.pack'); Label='material1(材质)'}
)
foreach ($t in $targets) {
    $e06 += "=== 资源族: " + $t.Needle + "  （" + $t.Why + "）==="
    foreach ($pk in $packs) {
        if (-not (Test-Path -LiteralPath $pk.Path)) { $e06 += ("PACK MISSING = " + $pk.Path); continue }
        $fi = Get-Item -LiteralPath $pk.Path
        $names = Get-PackFullName $pk.Path $t.Needle
        $e06 += ("PACK = " + $pk.Label + "  " + $fi.Name + "  SIZE=" + $fi.Length + "  MTIME=" + $fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
        if (@($names).Count -eq 0) { $e06 += "  RESULT = NOT_FOUND" }
        else { foreach ($n in $names) { $e06 += ("  ENTRY = " + $n + "   -> FOUND") } }
    }
    $e06 += ""
}
$e06 += "=== 精确路径核对（按 itemdb 里的资源名拼标准目录）==="
$exact = @(
    @{Pack=(Join-Path $Client 'package\gfx1_SQ.pack'); Name='gfx\char\item\mesh\item_goddess_wing.pmg'},
    @{Pack=(Join-Path $Client 'package\gfx2_SQ.pack'); Name='gfx\image\item_goddess_wing_2.dds'},
    @{Pack=(Join-Path $Client 'package\gfx1_SQ.pack'); Name='gfx\char\item\mesh\item_dungeon_wing_i.pmg'},
    @{Pack=(Join-Path $Client 'package\gfx2_SQ.pack'); Name='gfx\image\item_dungeon_wing.dds'}
)
foreach ($x in $exact) {
    $r = Get-PackEntries $x.Pack $x.Name
    $e06 += ("NEEDLE = " + $x.Name + "  PACK = " + (Split-Path $x.Pack -Leaf) + "  RESULT = " + $r.Result)
}
W 'E06_gfx_icons.txt' $e06

# ---------------- E07 youyou.mint 现役基线 ----------------
$e07 = @()
$e07 += "G22-458 E07 现役 youyou.mint 基线（只读）"
$e07 += "PATH = $Ch1Youyou"
$e07 += "SIZE = " + (Get-Item -LiteralPath $Ch1Youyou).Length + "  ENCODING = " + (BOM $Ch1Youyou) + "  SHA256 = " + (SH $Ch1Youyou)
$yyText = ReadText $Ch1Youyou
$yyLines = $yyText -split "`r?`n"
$e07 += "LINES = " + $yyLines.Count
$e07 += "AddTab 次数 = " + ([regex]::Matches($yyText, 'AddTab\(')).Count
$e07 += "AddItemEx 次数 = " + ([regex]::Matches($yyText, 'AddItemEx\(')).Count
$e07 += ""
$e07 += "=== AddTab 定义（原文行号）==="
for ($i = 0; $i -lt $yyLines.Count; $i++) {
    if ($yyLines[$i] -match 'AddTab\(') { $e07 += ("L" + ($i + 1) + "`t" + $yyLines[$i].Trim()) }
}
$e07 += ""
$e07 += "=== AddItemEx 全量（行号 / tab / id / count / price / 名称解析 / 注释）==="
$tabNow = ''
$cntYy = 0
for ($i = 0; $i -lt $yyLines.Count; $i++) {
    $ln = $yyLines[$i]
    $mt = [regex]::Match($ln, 'tabname\s*=\s*"([^"]*)"')
    if ($mt.Success) { $tabNow = $mt.Groups[1].Value }
    $m = [regex]::Match($ln, 'AddItemEx\([^,]+,\s*`id:(\d+)\s+count:(\d+)\s+price:(\d+)`\s*\)\s*;?\s*(//.*)?')
    if ($m.Success) {
        $cntYy++
        $id = $m.Groups[1].Value; $c = $m.Groups[2].Value; $pr = $m.Groups[3].Value; $cm = $m.Groups[4].Value
        $name = '?'
        if ($ch1Map.ContainsKey($id)) {
            $b = $ch1Map[$id]
            $nk = [regex]::Match((Get-Field $b 'Text_Name1'), 'xml\.itemdb\.([^\]"]+)\]').Groups[1].Value
            $name = if ($txtDict.ContainsKey($nk)) { $txtDict[$nk] } else { (Get-Field $b 'Text_Name0') }
        } else { $name = '<itemdb 无此 ID>' }
        $e07 += ("L" + ($i + 1) + "`t" + $tabNow + "`t" + $id + "`tcount=" + $c + "`tprice=" + $pr + "`t" + $name + "`t" + $cm)
    }
}
$e07 += "统计：AddItemEx 解析条数 = $cntYy"
$e07 += ""
$e07 += "=== 未被解析规则命中的 AddItemEx 行（如实列出）==="
$missY = 0
for ($i = 0; $i -lt $yyLines.Count; $i++) {
    if ($yyLines[$i] -match 'AddItemEx\(' -and $yyLines[$i] -notmatch '`id:') { $e07 += ("L" + ($i + 1) + "`t" + $yyLines[$i].Trim()); $missY++ }
}
$e07 += "未命中行数 = $missY"
W 'E07_youyou_baseline.txt' $e07

# ---------------- E08 shangdian.mint 逐条注释一致性审计（P4） ----------------
$e08 = @()
$e08 += "G22-458 E08 shangdian.mint 注释一致性审计（只读；P4 误标追踪）"
$e08 += "PATH = $Ch1Shangdian"
$e08 += "SIZE = " + (Get-Item -LiteralPath $Ch1Shangdian).Length + "  ENCODING = " + (BOM $Ch1Shangdian) + "  SHA256 = " + (SH $Ch1Shangdian)
$sdText = ReadText $Ch1Shangdian
$sdLines = $sdText -split "`r?`n"
$e08 += "LINES = " + $sdLines.Count + "  AddTab = " + ([regex]::Matches($sdText, 'AddTab\(')).Count + "  AddItemEx = " + ([regex]::Matches($sdText, 'AddItemEx\(')).Count
$e08 += ""
$e08 += "=== 一、L40–L60 原文 ==="
for ($i = 39; $i -lt 60 -and $i -lt $sdLines.Count; $i++) { $e08 += ("L" + ($i + 1) + "`t" + $sdLines[$i]) }
$e08 += ""
$e08 += "=== 二、逐条解析（行号 / tab / id / count / price / 实际名称 / 注释 / 判定）==="
$tabNow2 = ''
$cntSd = 0; $mismatch = 0
for ($i = 0; $i -lt $sdLines.Count; $i++) {
    $ln = $sdLines[$i]
    $mt = [regex]::Match($ln, 'tabname\s*=\s*"([^"]*)"')
    if ($mt.Success) { $tabNow2 = $mt.Groups[1].Value }
    $m = [regex]::Match($ln, 'AddItemEx\([^,]+,\s*`id:(\d+)\s+count:(\d+)\s+price:(\d+)`\s*\)\s*;?\s*(//.*)?')
    if ($m.Success) {
        $cntSd++
        $id = $m.Groups[1].Value; $c = $m.Groups[2].Value; $pr = $m.Groups[3].Value; $cm = $m.Groups[4].Value
        $name = '?'; $key = ''
        if ($ch1Map.ContainsKey($id)) {
            $b = $ch1Map[$id]
            $key = [regex]::Match((Get-Field $b 'Text_Name1'), 'xml\.itemdb\.([^\]"]+)\]').Groups[1].Value
            $name = if ($txtDict.ContainsKey($key)) { $txtDict[$key] } else { (Get-Field $b 'Text_Name0') }
        } else { $name = '<itemdb 无此 ID>' }
        $verdict = 'NO_COMMENT'
        if ($cm -ne '') {
            $cmTxt = ($cm -replace '^//\s*', '').Trim()
            if ($name -eq $cmTxt) { $verdict = 'MATCH' }
            elseif ($name -like "*$cmTxt*" -or $cmTxt -like "*$name*") { $verdict = 'NEAR' }
            else { $verdict = 'MISMATCH'; $mismatch++ }
        }
        $e08 += ("L" + ($i + 1) + "`t" + $tabNow2 + "`t" + $id + "`tcount=" + $c + "`tprice=" + $pr + "`t实际=" + $name + "`t键=" + $key + "`t注释=" + $cm + "`t" + $verdict)
    }
}
$e08 += ""
$e08 += "统计：解析条数 = $cntSd   注释与实际名称不一致(MISMATCH) = $mismatch"
$e08 += ""
$e08 += "=== 三、未被解析规则命中的 AddItemEx 行（如实列出，避免漏项）==="
$miss = 0
for ($i = 0; $i -lt $sdLines.Count; $i++) {
    if ($sdLines[$i] -match 'AddItemEx\(' -and $sdLines[$i] -notmatch '`id:') { $e08 += ("L" + ($i + 1) + "`t" + $sdLines[$i].Trim()); $miss++ }
}
$e08 += "未命中行数 = $miss"
W 'E08_shangdian_audit.txt' $e08

# ---------------- E09 全服商城脚本清点 ----------------
$e09 = @()
$e09 += "G22-458 E09 全服 NPC 商城脚本清点（只读）"
$e09 += "判据：现役 script 目录（data\script\Zhengzong，排除 _bak 备份区）下 *.mint 含 npcshop.AddItemEx / AddTab"
$allMint = @(Get-ChildItem -LiteralPath $Prod -Recurse -Filter '*.mint' -File -ErrorAction SilentlyContinue)
$activeMint = @($allMint | Where-Object { $_.FullName -match '\\data\\script\\Zhengzong\\' -and $_.FullName -notmatch '\\_bak\\' })
$e09 += "mint 文件总数（全 Prod，含 _bak/母本）= " + $allMint.Count
$e09 += "现役 script 目录 mint 文件数 = " + $activeMint.Count
$withShop = 0
$shopFiles = @()
foreach ($f in ($activeMint | Sort-Object FullName)) {
    $t = ReadText $f.FullName
    $aT = ([regex]::Matches($t, 'AddTab\(')).Count
    $aI = ([regex]::Matches($t, 'AddItemEx\(')).Count
    if ($aT -gt 0 -or $aI -gt 0) {
        $withShop++
        $shopFiles += [pscustomobject]@{ Path=$f.FullName.Substring($Prod.Length + 1); AddTab=$aT; AddItemEx=$aI; Size=$f.Length; Sha=(SH $f.FullName) }
    }
}
$e09 += "现役目录中含商城调用的脚本数 = $withShop"
$e09 += ""
$e09 += "=== 一、现役目录中定义 AddTab 的商城脚本 ==="
foreach ($x in ($shopFiles | Where-Object { $_.AddTab -gt 0 } | Sort-Object Path)) {
    $e09 += ("SHOP  " + $x.Path + "  AddTab=" + $x.AddTab + "  AddItemEx=" + $x.AddItemEx + "  SIZE=" + $x.Size + "  SHA256=" + $x.Sha)
}
$e09 += ""
$e09 += "=== 二、仅出现 AddItemEx 而无 AddTab 的脚本（数量汇总，逐条明细见 457 同源扫描惯例，不逐条铺开）==="
$only = @($shopFiles | Where-Object { $_.AddTab -eq 0 })
$e09 += "脚本数 = " + $only.Count + "   合计 AddItemEx 出现次数 = " + (($only | Measure-Object -Property AddItemEx -Sum).Sum)
$e09 += "（这些属于随包下发的官方 NPC 商店脚本，非本服自定义；本轮不逐条审计）"
$e09 += ""
$e09 += "=== 绑定 NPC 方式（youyou.mint 原文关键行）==="
$e09 += "CreateShop 名称: " + ([regex]::Match($yyText, 'CreateShop\(`([^`]+)`').Groups[1].Value)
$e09 += "SetPulseInterval: " + ([regex]::Match($yyText, 'SetPulseInterval\(([^)]*)\)').Groups[1].Value)
W 'E09_shop_scripts_inventory.txt' $e09

# ---------------- E10 历史来源：shangdian 各副本 + 40000019 出现位置 ----------------
$e10 = @()
$e10 += "G22-458 E10 shangdian.mint 全副本与 40000019 全库出现位置（只读）"
$e10 += ""
$e10 += "=== 一、shangdian*.mint 全部副本（含 data_2025原版 / MagicPacker 母本）==="
foreach ($f in @(Get-ChildItem -LiteralPath $Root -Recurse -Filter 'shangdian*.mint' -File -ErrorAction SilentlyContinue | Sort-Object FullName)) {
    $t = ReadText $f.FullName
    $e10 += ($f.FullName + "  SIZE=" + $f.Length + "  MTIME=" + $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + "  SHA256=" + (SH $f.FullName))
    $e10 += ("  AddItemEx=" + ([regex]::Matches($t, 'AddItemEx\(')).Count + "  含40000019=" + $(if ($t -match 'id:40000019') { 'YES' } else { 'NO' }))
    $e10 += ("  蜜蜡翅膀注释行 = " + (([regex]::Matches($t, '//蜜蜡翅膀')).Count))
}
$e10 += ""
$e10 += "=== 一之二、各副本中「蜜蜡翅膀/地下城蜜蜡翅膀」相关行原文（定位注释来源）==="
foreach ($f in @(Get-ChildItem -LiteralPath $Root -Recurse -Filter 'shangdian*.mint' -File -ErrorAction SilentlyContinue | Sort-Object FullName)) {
    $t = ReadText $f.FullName
    $ls = $t -split "`r?`n"
    $e10 += ("--- " + $f.FullName)
    $n = 0
    for ($i = 0; $i -lt $ls.Count; $i++) {
        if ($ls[$i] -match '蜜蜡翅膀') { $e10 += ("  L" + ($i + 1) + "`t" + $ls[$i].Trim()); $n++ }
    }
    if ($n -eq 0) { $e10 += "  （无蜜蜡翅膀相关行）" }
}
$e10 += ""
$e10 += "=== 二、40000019 在 script 层的全部出现位置 ==="
$hits4 = 0
foreach ($f in ($allMint)) {
    $t = ReadText $f.FullName
    if ($t -match '40000019') {
        $hits4++
        $e10 += ($f.FullName.Substring($Prod.Length + 1) + "  SHA256=" + (SH $f.FullName) + "  次数=" + ([regex]::Matches($t, '40000019')).Count)
    }
}
$e10 += "含 40000019 的 mint 文件数 = $hits4"
$e10 += ""
$e10 += "=== 三、原始压缩包 / 归档中的 shangdian（只读枚举文件名，不解包不写盘）==="
foreach ($f in @(Get-ChildItem -LiteralPath (Join-Path $Root '07_Archives') -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'shangdian|script|server' } | Select-Object -First 40)) {
    $e10 += ($f.FullName + "  " + $f.Length + "  " + $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
}
W 'E10_history_sources.txt' $e10

# ---------------- E11 457 结论复用（40000019 定性） ----------------
$e11 = @()
$e11 += "G22-458 E11 复用 G22-457 已采集证据（不重复取证，只引用哈希与结论）"
$d457 = Join-Path $Root '07_Deploy\G22-457'
foreach ($n in @('evidence\E08_itemdb_40000019_node.txt','evidence\E13_name_texts.txt','ITEM_40000019_AUDIT.md','SHA256SUMS.txt')) {
    $p = Join-Path $d457 $n
    if (Test-Path -LiteralPath $p) { $e11 += ($p + "  SIZE=" + (Get-Item -LiteralPath $p).Length + "  SHA256=" + (SH $p)) }
    else { $e11 += ($p + "  MISSING") }
}
$e11 += ""
$e11 += "=== 457 结论原文摘录（ITEM_40000019_AUDIT.md 判定段）==="
$audit = Join-Path $d457 'ITEM_40000019_AUDIT.md'
if (Test-Path -LiteralPath $audit) {
    $at = ReadText $audit
    $idx = $at.IndexOf('## ')
    $e11 += ($at.Substring(0, [Math]::Min(1600, $at.Length)) -split "`r?`n")
}
W 'E11_457_reuse.txt' $e11

# ---------------- 汇总 ----------------
"=== 采集完成 ==="
Get-ChildItem -LiteralPath $OutDir -File | ForEach-Object { $_.Name + "  " + $_.Length + "  " + (SH $_.FullName) }
