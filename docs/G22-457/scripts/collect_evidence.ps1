# G22-457 / collect_evidence.ps1  (脚本 1/3：证据采集)
# 只读采集 G22-457 全部 13 件证据（E01–E13）。不写 Production、不启停服务、不跑 BAT。
# 可重复执行，幂等（除 E03 中的采集时点与哈希外，内容一致）。
# 用法：pwsh -NoProfile -File collect_evidence.ps1 [-OutDir <目录>]
param(
    [string]$OutDir = (Join-Path $PSScriptRoot '..\evidence')
)
$ErrorActionPreference = 'Stop'
$OutDir = [IO.Path]::GetFullPath($OutDir)
if (-not (Test-Path -LiteralPath $OutDir)) { New-Item -ItemType Directory -Path $OutDir | Out-Null }

$Prod   = 'D:\G22_CENTER\01_Server\Production'
$Ch1    = Join-Path $Prod 'GameServer64_ch1'
$House  = Join-Path $Prod 'GameServer64_house'
$MintCh1   = Join-Path $Ch1   'data\script\Zhengzong\enternpc\youyou.mint'
$MintHouse = Join-Path $House 'data\script\Zhengzong\enternpc\youyou.mint'
$ItemDbCh1 = Join-Path $Ch1 'data\db\itemdb.xml'
$Loose     = 'D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt'
$Pack470   = 'D:\G22_CENTER\02_Client\Client\package\470_SQ.pack'
$Gfx1      = 'D:\G22_CENTER\02_Client\Client\package\gfx1_SQ.pack'
$Gfx2      = 'D:\G22_CENTER\02_Client\Client\package\gfx2_SQ.pack'
$Backup456 = 'D:\G22_CENTER\03_Project_Memory\_backups\g22_456_20261229_110903'
$S456      = 'D:\G22_CENTER\07_Deploy\G22-456\scripts'
$Git       = 'C:\Program Files\Git\cmd\git.exe'
$Repo      = 'D:\G22_CENTER\04_Repository\g22-ops'
$MemPs1    = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'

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
        $o += "RESULT = NOT_FOUND（该条目名未出现在本 pack 头部索引）"
    } else {
        foreach ($h in $r.Hits) {
            $o += "ENTRY = $($h.Name)"
            $o += ("  FLAG=0x{0:X2} SEED={1} OFF={2} CS={3} US={4} ISC={5} INFO@{6} ABS={7}" -f $h.Flag,$h.Seed,$h.Off,$h.CS,$h.US,$h.ISC,$h.InfoOffset,$h.Abs)
        }
        $o += "RESULT = " + $r.Result
    }
    return $o
}

# ---------------- E01 环境 ----------------
$lines = @()
$lines += "# E01 环境与工具（G22-457，只读采集）"
$lines += "采集时间 = " + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
$lines += "PWshVersion = " + $PSVersionTable.PSVersion.ToString()
$lines += "CurrentUser = " + [Environment]::UserName
$lines += "IsAdmin = " + ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$lines += "Machine = " + [Environment]::MachineName
foreach ($p in @($Prod,$Ch1,$House,$MintCh1,$MintHouse,$ItemDbCh1,$Loose,$Pack470,$Gfx1,$Gfx2,$Backup456,$Repo)) {
    $lines += "EXISTS[{0}] = {1}" -f $p, (Test-Path -LiteralPath $p)
}
$lines += "PYTHON_ON_PATH = " + [bool](Get-Command python -ErrorAction SilentlyContinue)
$lines += "SQLITE3_ON_PATH = " + [bool](Get-Command sqlite3 -ErrorAction SilentlyContinue)
$lines += "GIT_EXE_EXISTS = " + (Test-Path -LiteralPath $Git)
$lines += "REPO_IS_GIT = " + (Test-Path -LiteralPath (Join-Path $Repo '.git'))
$lines += "PRODUCTION_IS_GIT = " + (Test-Path -LiteralPath (Join-Path $Prod '.git'))
$lines += "ARCH_RULE = 不启停服务、不跑 BAT、不建测试服/隔离服（本轮适用范围见 REPORT.md）"
W 'E01_environment.txt' $lines

# ---------------- E02 Git 基线 ----------------
$lines = @()
$lines += "# E02 Git 基线（只读）"
$lines += "REPO = $Repo"
$head = (& $Git -C $Repo rev-parse HEAD).Trim()
$lines += "HEAD = $head"
$lines += "HEAD_SUBJECT = " + (& $Git -C $Repo log -1 --pretty=%s).Trim()
foreach ($t in @('g22-456-final','g22-456-final-r1')) {
    $lines += "TAG[$t] = " + ((& $Git -C $Repo rev-parse "$t^{commit}" 2>$null) | Out-String).Trim()
}
$lines += "TAGS_G22_45X = " + ((& $Git -C $Repo tag --list 'g22-45*') -join ', ')
$lines += "REMOTES = " + ((& $Git -C $Repo remote -v) -join ' | ')
$lines += "STATUS_PORCELAIN = " + ((@(& $Git -C $Repo status --porcelain) | ForEach-Object { $_ }) -join ' ;; ')
W 'E02_git_baseline.txt' $lines

# ---------------- E03 mem baseline ----------------
$lines = @()
$lines += "# E03 记忆系统基线（mem.ps1 baseline，只读）"
$lines += "MEM_PS1 = $MemPs1"
$lines += "MEM_PS1_EXISTS = " + (Test-Path -LiteralPath $MemPs1)
if (Test-Path -LiteralPath $MemPs1) {
    $out = & pwsh -NoProfile -File $MemPs1 baseline 2>&1
    $lines += "EXITCODE = $LASTEXITCODE"
    $lines += "---- baseline 输出开始 ----"
    foreach ($o in $out) { $lines += ([string]$o) }
    $lines += "---- baseline 输出结束 ----"
}
W 'E03_mem_baseline.txt' $lines

# ---------------- E04 现役 mint 指纹 ----------------
$lines = @()
$lines += "# E04 现役 youyou.mint 指纹（G22-456 改动对象，本轮不得变化）"
foreach ($p in @($MintCh1,$MintHouse)) {
    $i = Get-Item -LiteralPath $p
    $lines += "FILE = $($i.FullName)"
    $lines += "  SIZE = $($i.Length)   MTIME = $($i.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))   ENC = $(BOM $p)"
    $lines += "  SHA256 = $(SH $p)"
}
$lines += "EXPECT_SIZE = 13880"
$lines += "EXPECT_SHA256 = 91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF"
$lines += "MATCH_CH1 = " + ((SH $MintCh1) -eq '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF')
$lines += "MATCH_HOUSE = " + ((SH $MintHouse) -eq '91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF')
$junc = Get-Item -LiteralPath 'D:\g22\_newshop\server' -Force -ErrorAction SilentlyContinue
if ($junc) {
    $lines += "JUNCTION_PATH = D:\g22\_newshop\server"
    $lines += "  LinkType = $($junc.LinkType)"
    $lines += "  Target   = $($junc.Target -join ',')"
}
W 'E04_mint_current_hash.txt' $lines

# ---------------- E05 456 备份清单 ----------------
$lines = @()
$lines += "# E05 G22-456 备份目录清单（回滚依据，本轮只读）"
$lines += "BACKUP_DIR = $Backup456"
$lines += "EXISTS = " + (Test-Path -LiteralPath $Backup456)
if (Test-Path -LiteralPath $Backup456) {
    foreach ($f in (Get-ChildItem -LiteralPath $Backup456 -File | Sort-Object Name)) {
        $lines += "FILE = $($f.Name)  SIZE=$($f.Length)  SHA256=$(SH $f.FullName)"
    }
} else { $lines += "BLOCKED = 备份目录不存在，回滚依据缺失" }
W 'E05_backup_456_manifest.txt' $lines

# ---------------- E06 AddItemEx / AddTab 计数 ----------------
$lines = @()
$lines += "# E06 youyou.mint 商品与分类条目计数（G22-456 未改动商品结构之证据）"
$lines += "FILE = $MintCh1"
$t = [IO.File]::ReadAllText($MintCh1, [Text.Encoding]::Unicode)
$L = $t -split "`r?`n"
$addItem = @(); $addTab = @()
for ($i = 0; $i -lt $L.Count; $i++) {
    if ($L[$i] -match 'npcshop\.AddItemEx') { $addItem += ($i + 1) }
    if ($L[$i] -match 'npcshop\.AddTab')   { $addTab  += ($i + 1) }
}
$lines += "TOTAL_LINES = $($L.Count)"
$lines += "ADDITEMEX_COUNT = $($addItem.Count)"
$lines += "ADDTAB_COUNT = $($addTab.Count)"
$lines += "ADDITEMEX_LINES = " + ($addItem -join ',')
$lines += "ADDTAB_LINES = " + ($addTab -join ',')
$lines += "---- AddTab 原文 ----"
foreach ($n in $addTab) { $lines += ("L{0}: {1}" -f $n, $L[$n-1].Trim()) }
$hits = @($L | Where-Object { $_ -match 'AddItemEx' -and $_ -match '40000019' })
$lines += "ADDITEMEX_40000019_HITS = $($hits.Count)"
W 'E06_mint_additemex_count.txt' $lines

# ---------------- E07 源脚本与现役的 40000019 ----------------
$lines = @()
$lines += "# E07 40000019 在商城脚本中的出处与现役收录状态"
$ShopCh1 = Join-Path $Ch1 'data\script\Zhengzong\shangdian.mint'
$lines += "SOURCE_FILE = $ShopCh1"
$lines += "SOURCE_SIZE = " + (Get-Item -LiteralPath $ShopCh1).Length
$lines += "SOURCE_SHA256 = " + (SH $ShopCh1)
$ts = [IO.File]::ReadAllText($ShopCh1, [Text.Encoding]::Unicode)
$Ls = $ts -split "`r?`n"
$lines += "SOURCE_TOTAL_LINES = $($Ls.Count)"
for ($i = 0; $i -lt $Ls.Count; $i++) {
    if ($Ls[$i] -match '40000019') { $lines += ("SOURCE L{0}: {1}" -f ($i + 1), $Ls[$i].Trim()) }
}
$lines += "SOURCE_40000019_HITS = " + (@($Ls | Where-Object { $_ -match '40000019' }).Count)
$lines += ""
$lines += "ACTIVE_FILE = $MintCh1"
$lines += "ACTIVE_SIZE = " + (Get-Item -LiteralPath $MintCh1).Length
$lines += "ACTIVE_SHA256 = " + (SH $MintCh1)
$lines += "ACTIVE_40000019_HITS = " + (@($L | Where-Object { $_ -match '40000019' }).Count)
W 'E07_shop_40000019_source.txt' $lines

# ---------------- E08 itemdb 节点原文 ----------------
$lines = @()
$lines += "# E08 itemdb.xml 中 ID=40000019 的完整定义（权威来源）"
$lines += "FILE = $ItemDbCh1"
$lines += "SIZE = " + (Get-Item -LiteralPath $ItemDbCh1).Length
$lines += "SHA256 = " + (SH $ItemDbCh1)
$hit = Select-String -LiteralPath $ItemDbCh1 -Pattern 'ID="40000019"' -Encoding UTF8
$lines += "NODE_HITS = " + (@($hit).Count)
foreach ($h in $hit) {
    $lines += "LINE = $($h.LineNumber)"
    $lines += "RAW  = " + $h.Line.Trim()
}
W 'E08_itemdb_40000019_node.txt' $lines

# ---------------- E09 八副本一致性 ----------------
$lines = @()
$lines += "# E09 八份 itemdb.xml 中 ID=40000019 节点文本一致性（ID 冲突核验）"
$ref = $null
foreach ($p in @("$Ch1\data\db\itemdb.xml","$House\data\db\itemdb.xml","$Prod\Coordinator64\data\db\itemdb.xml","$Prod\NpcClient_ch1\data\db\itemdb.xml","$Prod\NpcClient_house\data\db\itemdb.xml","$Prod\LoginServer64\data\db\itemdb.xml","$Prod\AuctionServer\data\db\itemdb.xml","$Prod\publish\itemdb.xml")) {
    if (-not (Test-Path -LiteralPath $p)) { $lines += "MISSING = $p"; continue }
    $h = Select-String -LiteralPath $p -Pattern 'ID="40000019"' -Encoding UTF8
    $l = if ($h) { $h[0].Line.Trim() } else { '' }
    if (-not $ref -and $l) { $ref = $l }
    $lines += "FILE = $p"
    $lines += "  NODE_COUNT = " + (@($h).Count)
    $lines += "  NODE_LEN = " + $l.Length + "   NODE_EQUALS_REF = " + ($l -ceq $ref)
    $lines += "  FILE_SHA256_12 = " + (SH $p).Substring(0,12)
}
$lines += "REF_LEN = " + $ref.Length
W 'E09_itemdb_copies_identical.txt' $lines

# ---------------- E10/E11 图标资源（当前 pack 内） ----------------
W 'E10_gfx1_item_book_001_i.txt' (Format-PackScan (Get-PackEntries $Gfx1 'gfx\char\item\mesh\item_book_001_i.pmg'))
W 'E11_gfx2_item_checkbook_03.txt' (Format-PackScan (Get-PackEntries $Gfx2 'gfx\image2\inven\item\item_checkbook_03.dds'))

# ---------------- E12 470 包内 sq00443（复用 456 只读探针） ----------------
$probe = Join-Path $S456 'pack_probe.ps1'
if (Test-Path -LiteralPath $probe) {
    $o = & pwsh -NoProfile -File $probe -Needle 'sq00443' 2>&1
    W 'E12_pack470_sq00443_probe.txt' (@($o | ForEach-Object { [string]$_ }))
} else {
    W 'E12_pack470_sq00443_probe.txt' @('# BLOCKED', 'G22-456 pack_probe.ps1 不存在，无法复核 470 包内 sq00443')
}

# ---------------- E13 名称文本 ----------------
$lines = @()
$lines += "# E13 名称键文本（松散表 + 蜜蜡翅膀相关数字键）"
$lines += "LOOSE = $Loose"
$lines += "LOOSE_SIZE = " + (Get-Item -LiteralPath $Loose).Length
$lines += "LOOSE_SHA256 = " + (SH $Loose)
$tl = [IO.File]::ReadAllLines($Loose, [Text.Encoding]::UTF8)
for ($i = 0; $i -lt $tl.Count; $i++) {
    if ($tl[$i] -match '^(sq00443|sq00456)\b') { $lines += ("L{0}: {1}" -f ($i + 1), $tl[$i]) }
}
$lines += "---- 含『蜜蜡翅膀』的文本键（前 24 条）----"
$n = 0
for ($i = 0; $i -lt $tl.Count; $i++) {
    if ($tl[$i] -match '蜜蜡翅膀') { $lines += ("L{0}: {1}" -f ($i + 1), $tl[$i]); $n++; if ($n -ge 24) { break } }
}
$lines += "WAXEN_KEY_SAMPLE_COUNT = $n"
W 'E13_name_texts.txt' $lines

"=== 采集完成，evidence 目录清单 ==="
Get-ChildItem -LiteralPath $OutDir -File | Sort-Object Name | ForEach-Object { "{0}  {1}  {2}" -f $_.Name, $_.Length, (SH $_.FullName) }
