# G22-367 A 段：编码/行数边界测试
# 目的：用独立样本证明 Get-TextShape367 在"无 BOM 非 UTF-8 / UTF-16 奇数长度 / UTF-32 / 空文件 /
#       单独 CR / 末尾换行有无 / BOM-only / UTF-32LE 与 UTF-16LE 分型顺序"上行为符合预期。
# 退出码：0 = 全部用例符合预期；非 0 = 失败用例数（任意断言失败必须非零）
# 负例自检：-InjectFailure 会故意把一条预期改错，用于证明本测试确实能把错误判成 FAIL。
[CmdletBinding()]
param(
    [string]$OutDir = (Join-Path $PSScriptRoot 'samples'),
    [switch]$InjectFailure
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'TextShape367.ps1')

# 注意：PowerShell 函数返回数组会被展开成管线流，必须用一元逗号 ,(...) 保住 byte[] 类型
function B { param([int[]]$a) return ,([byte[]]$a) }
function U8 { param([string]$s) return ,((New-Object Text.UTF8Encoding($false)).GetBytes($s)) }
function U16LE { param([string]$s) return ,((New-Object Text.UnicodeEncoding($false, $false)).GetBytes($s)) }
function U16BE { param([string]$s) return ,((New-Object Text.UnicodeEncoding($true, $false)).GetBytes($s)) }
function U32LE { param([string]$s) return ,((New-Object Text.UTF32Encoding($false, $false)).GetBytes($s)) }
function U32BE { param([string]$s) return ,((New-Object Text.UTF32Encoding($true, $false)).GetBytes($s)) }
function MergeBytes {
    param([object[]]$parts)
    $l = New-Object System.Collections.Generic.List[byte]
    foreach ($p in $parts) { foreach ($x in $p) { $l.Add([byte]$x) } }
    return ,($l.ToArray())
}

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# name, bytes, 期望 Encoding, 期望 Trusted, 期望 Lines($null=不可信/不给), 期望 LoneCR($null=不校验), 说明
$cases = @(
    @{ n='01_utf8_bom.txt';            b=(MergeBytes @((B 0xEF,0xBB,0xBF),(U8 "a`r`nb")));                 e='UTF-8';      t=$true;  l=2;    cr=$null; d='UTF-8 BOM + CRLF' }
    @{ n='02_utf8_nobom.txt';          b=(U8 "a`r`nb");                                              e='UTF-8(noBOM)'; t=$true; l=2;   cr=$null; d='无 BOM ASCII' }
    @{ n='03_utf8_nobom_cn.txt';       b=(U8 "莱恩`r`n村民");                                        e='UTF-8(noBOM)'; t=$true; l=2;   cr=$null; d='无 BOM 中文 UTF-8' }
    @{ n='04_gbk_nobom.txt';           b=(B 0xC4,0xE3,0xBA,0xC3);                                    e='UNKNOWN';    t=$false; l=$null; cr=$null; d='GBK 字节、无 BOM、非合法 UTF-8' }
    @{ n='05_utf8_truncated.txt';      b=(B 0x61,0xE4,0xBD);                                         e='UNKNOWN';    t=$false; l=$null; cr=$null; d='截断的三字节序列' }
    @{ n='06_utf8_bom_badbody.txt';    b=(MergeBytes @((B 0xEF,0xBB,0xBF),(B 0xC4,0xE3)));                  e='UNKNOWN';    t=$false; l=$null; cr=$null; d='UTF-8 BOM 后非法字节' }
    @{ n='07_utf16le_bom.txt';         b=(MergeBytes @((B 0xFF,0xFE),(U16LE "a`r`nb")));                    e='UTF-16LE';   t=$true;  l=2;    cr=$null; d='UTF-16LE + BOM' }
    @{ n='08_utf16be_bom.txt';         b=(MergeBytes @((B 0xFE,0xFF),(U16BE "a`r`nb")));                    e='UTF-16BE';   t=$true;  l=2;    cr=$null; d='UTF-16BE + BOM' }
    @{ n='09_utf32le_bom.txt';         b=(MergeBytes @((B 0xFF,0xFE,0x00,0x00),(U32LE "a`r`nb")));          e='UTF-32LE';   t=$true;  l=2;    cr=$null; d='UTF-32LE：若不先判 4 字节会被误判 UTF-16LE' }
    @{ n='10_utf32be_bom.txt';         b=(MergeBytes @((B 0x00,0x00,0xFE,0xFF),(U32BE "a`r`nb")));          e='UTF-32BE';   t=$true;  l=2;    cr=$null; d='UTF-32BE' }
    @{ n='11_utf16le_odd.txt';         b=(B 0xFF,0xFE,0x61,0x00,0x62);                               e='UTF-16LE';   t=$false; l=$null; cr=$null; d='UTF-16 奇数长度' }
    @{ n='12_empty.txt';               b=[byte[]]@();                                                        e='EMPTY';      t=$true;  l=0;    cr=$null; d='空文件' }
    @{ n='13_lone_cr.txt';             b=(U8 "a`rb`rc");                                              e='UTF-8(noBOM)'; t=$true; l=3;   cr=2;     d='单独 CR 换行' }
    @{ n='14_no_trailing_nl.txt';      b=(U8 "a`nb");                                                 e='UTF-8(noBOM)'; t=$true; l=2;   cr=$null; d='末尾无换行' }
    @{ n='15_trailing_lf.txt';         b=(U8 "a`nb`n");                                               e='UTF-8(noBOM)'; t=$true; l=2;   cr=$null; d='末尾有 LF 不多算一行' }
    @{ n='16_trailing_crlf.txt';       b=(U8 "a`r`nb`r`n");                                           e='UTF-8(noBOM)'; t=$true; l=2;   cr=$null; d='末尾有 CRLF 不多算一行' }
    @{ n='17_mixed_eol.txt';           b=(U8 "a`r`nb`rc`nd");                                         e='UTF-8(noBOM)'; t=$true; l=4;   cr=1;     d='CRLF+CR+LF 混合' }
    @{ n='18_utf8_bom_only.txt';       b=(B 0xEF,0xBB,0xBF);                                         e='UTF-8';      t=$true;  l=0;    cr=$null; d='仅 BOM' }
    @{ n='19_utf16le_bom_only.txt';    b=(B 0xFF,0xFE);                                               e='UTF-16LE';   t=$true;  l=0;    cr=$null; d='仅 UTF-16LE BOM' }
    @{ n='20_utf32le_4bytes_only.txt'; b=(B 0xFF,0xFE,0x00,0x00);                                     e='UTF-32LE';   t=$true;  l=0;    cr=$null; d='仅 UTF-32LE BOM（长度 4）' }
)

if ($InjectFailure) {
    foreach ($c in $cases) { if ($c.n -eq '09_utf32le_bom.txt') { $c.l = 3; $c.d = $c.d + ' [故意注入错误预期]' } }
    "*** 负例自检模式：已故意把 09 的期望行数改为 3，本应产生 FAIL ***"
}

$total = 0; $pass = 0; $fail = 0; $failed = @()
"==== G22-367 编码边界测试 $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ===="
"样本目录: $OutDir"
""
"{0,-26} {1,-16} {2,-6} {3,-7} {4,-7} {5,-6} {6}" -f 'case','encoding','trusted','lines','expLine','result','note'

foreach ($c in $cases) {
    $p = Join-Path $OutDir $c.n
    [IO.File]::WriteAllBytes($p, [byte[]]$c.b)
    $r = Get-TextShape367 -Path $p
    $total++
    $okEnc = ($r.Encoding -eq $c.e)
    $okT = ($r.Trusted -eq $c.t)
    $okL = $true
    if ($c.l -eq $null) { $okL = ($r.Lines -eq $null) } else { $okL = ($r.Lines -eq $c.l) }
    $okCR = $true
    if ($c.cr -ne $null) { $okCR = ($r.LoneCR -eq $c.cr) }
    $ok = $okEnc -and $okT -and $okL -and $okCR
    if ($ok) { $pass++ } else { $fail++; $failed += $c.n }
    $expLine = if ($c.l -eq $null) { 'n/a' } else { [string]$c.l }
    $actLine = if ($r.Lines -eq $null) { 'n/a' } else { [string]$r.Lines }
    "{0,-26} {1,-16} {2,-6} {3,-7} {4,-7} {5,-6} {6}" -f $c.n, $r.Encoding, $r.Trusted, $actLine, $expLine, $(if ($ok) { 'PASS' } else { 'FAIL' }), $c.d
    if (-not $ok) {
        "    DETAIL: expected enc=$($c.e) trusted=$($c.t) lines=$expLine ; actual enc=$($r.Encoding) trusted=$($r.Trusted) lines=$actLine crlf=$($r.Crlf) loneCR=$($r.LoneCR) loneLF=$($r.LoneLF) byteLF=$($r.ByteLF) byteCR=$($r.ByteCR) note=$($r.Note)"
    }
}
""
"SUMMARY total=$total pass=$pass fail=$fail"
if ($fail -gt 0) { "FAILED CASES: " + ($failed -join ', ') }
if ($fail -gt 0) { exit $fail } else { exit 0 }



