<#
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

  G22 编年史 Info 表回填脚本（2026-12-01）
  来源：GameServer64_ch1\data\db\GameQuest + Quest 下所有含 <chronicle> 的任务 XML
  名称/关键词/分组/描述 通过 data\local\xml\quest.china.txt 的 _LT[xml.quest.N] 索引解析成中文
  目标：mabi_chronicle.dbo.chronicle_Info
  回滚：DELETE FROM mabi_chronicle.dbo.chronicle_Info （原表本来就 0 行）
  用法：pwsh -File D:\g22\_tools\fill_chronicle_info_20261201.ps1 [-WhatIf]
#>
param([switch]$WhatIf)

$ErrorActionPreference = 'Stop'
$srv = 'D:\g22\_newshop\server'
$questDirs = @("$srv\GameServer64_ch1\data\db\GameQuest", "$srv\GameServer64_ch1\data\db\Quest")
$ltFile = "$srv\GameServer64_ch1\data\local\xml\quest.china.txt"
$cs = "Server=.\SQLEXPRESS;Database=mabi_chronicle;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True"

# ---- 1. 载入中文字符串表 ----
$lt = @{}
$sr = New-Object System.IO.StreamReader($ltFile, [System.Text.Encoding]::UTF8)
while (($line = $sr.ReadLine()) -ne $null) {
    $tab = $line.IndexOf("`t")
    if ($tab -le 0) { continue }
    $id = $line.Substring(0, $tab).Trim()
    if ($id -match '^\d+$') { $lt[[int]$id] = $line.Substring($tab + 1).Trim() }
}
$sr.Close()
Write-Host "字符串表条目: $($lt.Count)"

function Resolve-LT([string]$s) {
    if ([string]::IsNullOrEmpty($s)) { return '' }
    return [regex]::Replace($s, '_LT\[xml\.quest\.(\d+)\]', {
        param($m)
        $id = [int]$m.Groups[1].Value
        if ($lt.ContainsKey($id)) { return $lt[$id] } else { return $m.Value }
    })
}

function Cut([string]$s, [int]$max) {
    if ($null -eq $s) { return '' }
    if ($s.Length -le $max) { return $s }
    return $s.Substring(0, $max)
}

# ---- 2. 扫描任务 XML ----
$rows = @{}
$unresolved = 0
foreach ($d in $questDirs) {
    if (-not (Test-Path $d)) { continue }
    foreach ($f in Get-ChildItem $d -Recurse -File -Filter *.xml) {
        $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
        if ($bytes.Length -lt 20) { continue }
        if ($bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) { $enc = [System.Text.Encoding]::Unicode }
        elseif ($bytes[0] -eq 0xFE -and $bytes[1] -eq 0xFF) { $enc = [System.Text.Encoding]::BigEndianUnicode }
        else { $enc = [System.Text.Encoding]::UTF8 }
        $t = $enc.GetString($bytes)
        if ($t -notmatch '<chronicle') { continue }
        $qid = ([regex]::Match($t, '<quest\s+id="(\d+)"')).Groups[1].Value
        if ($qid -eq '') { continue }
        $tag = ([regex]::Match($t, '<chronicle[^>]*>')).Value
        if ($tag -eq '') { continue }
        $rt = ([regex]::Match($tag, 'rankingtype="([^"]*)"')).Groups[1].Value
        $kw = ([regex]::Match($tag, 'keyword="([^"]*)"')).Groups[1].Value
        $ds = ([regex]::Match($tag, 'desc="([^"]*)"')).Groups[1].Value
        $gp = ([regex]::Match($tag, 'group="([^"]*)"')).Groups[1].Value
        $w  = ([regex]::Match($tag, 'width="(\d*)"')).Groups[1].Value
        $h  = ([regex]::Match($tag, 'height="(\d*)"')).Groups[1].Value
        $hn = ([regex]::Match($t, '<header[^>]*name="([^"]*)"')).Groups[1].Value
        $img = ([regex]::Match($tag, 'image="([^"]*)"')).Groups[1].Value

        $name = Cut (Resolve-LT $hn) 50
        if ($name -eq '') { $name = "任务 $qid" }
        $keyword = Cut (Resolve-LT $kw) 50
        $localtext = Cut (Resolve-LT $ds) 100
        $group = Cut (Resolve-LT $gp) 10
        if ($rt -ne 'time' -and $rt -ne 'count') { $rt = 'time' }
        if ("$name$keyword$localtext$group" -match '_LT\[') { $unresolved++ }

        $rows[[int]$qid] = [pscustomobject]@{
            questID = [int]$qid; questName = $name; keyword = $keyword; localtext = $localtext
            source = $img; width = $(if ($w -match '^\d+$') { [int]$w } else { 0 }); height = $(if ($h -match '^\d+$') { [int]$h } else { 0 })
            sort = $rt; group = $group
        }
    }
}
Write-Host "扫到编年史任务: $($rows.Count) （其中 $unresolved 条仍含未解析的 _LT 引用）"

if ($WhatIf) { $rows.Values | Select-Object -First 10 | Format-Table -AutoSize; $rows.Values | Export-Csv 'D:\g22\_tools\chronicle_info_preview.csv' -NoTypeInformation -Encoding UTF8; return }

# ---- 3. 写入数据库 ----
Add-Type -AssemblyName System.Data
$conn = New-Object System.Data.SqlClient.SqlConnection $cs
$conn.Open()
$tx = $conn.BeginTransaction()
try {
    $del = $conn.CreateCommand(); $del.Transaction = $tx
    $del.CommandText = 'DELETE FROM chronicle_Info'
    $deleted = $del.ExecuteNonQuery()

    $ins = $conn.CreateCommand(); $ins.Transaction = $tx
    $ins.CommandText = 'INSERT INTO chronicle_Info(questID,questName,keyword,localtext,source,width,height,sort,[group]) VALUES(@q,@n,@k,@l,@s,@w,@h,@t,@g)'
    foreach ($p in @('q','n','k','l','s','w','h','t','g')) { $null = $ins.Parameters.Add("@$p", [System.Data.SqlDbType]::NVarChar, 200) }
    $ins.Parameters['@w'].SqlDbType = [System.Data.SqlDbType]::SmallInt
    $ins.Parameters['@h'].SqlDbType = [System.Data.SqlDbType]::SmallInt
    $ins.Prepare()

    $ok = 0
    foreach ($r in $rows.Values) {
        $ins.Parameters['@q'].Value = $r.questID
        $ins.Parameters['@n'].Value = $r.questName
        $ins.Parameters['@k'].Value = $r.keyword
        $ins.Parameters['@l'].Value = $r.localtext
        $ins.Parameters['@s'].Value = $r.source
        $ins.Parameters['@w'].Value = $r.width
        $ins.Parameters['@h'].Value = $r.height
        $ins.Parameters['@t'].Value = $r.sort
        $ins.Parameters['@g'].Value = $r.group
        $ok += $ins.ExecuteNonQuery()
    }
    $tx.Commit()
    Write-Host "已写入 chronicle_Info: 清空 $deleted 行，插入 $ok 行"
} catch {
    $tx.Rollback()
    throw
} finally {
    $conn.Close()
}
