# G22-459 证据清单生成（只读文件后写清单本身）
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-459')
$ErrorActionPreference = 'Stop'
$Srv = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1'
$Cli = 'D:\G22_CENTER\02_Client\Client'

$rows = New-Object System.Collections.Generic.List[object]

function AddRow($id, $type, $path, $src, $level, $note) {
    if (-not (Test-Path -LiteralPath $path)) { throw "缺文件: $path" }
    $i = Get-Item -LiteralPath $path
    $h = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    $script:rows.Add([pscustomobject]@{
            id = $id; type = $type; path = $path; sha256 = $h; size = $i.Length; src = $src; level = $level; note = $note
        })
}

$ev = Join-Path $Root 'evidence'
AddRow 'E01' '证据' "$ev\E01_env_and_hashes.txt" '本机只读采集（Get-FileHash/Get-Item）' 'A' '环境与核心文件哈希基线'
AddRow 'E02' '证据' "$ev\E02_itemdb_nodes.txt" "$Srv\data\db\itemdb.xml" 'A' '四件目标节点原文 + onuse 计数 + prepareskill 分布'
AddRow 'E03' '证据' "$ev\E03_skill50003.txt" "$Srv\data\db\Skill\SkillInfo.xml + data\local\*" 'A' 'SkillID 50003 定义与中文名'
AddRow 'E04' '证据' "$ev\E04_servers_category_tokens.txt" "$Srv\StandardD64.dll（UTF-16 宽串）" 'A' 'Category/属性名令牌表与 itemdb 路径令牌'
AddRow 'E05' '证据' "$ev\E05_server_symbols.txt" "$Srv\StandardD64.dll / GameSystemD64.dll / SkillD64.dll（RTTI）" 'A' '读取点与传送/期限符号'
AddRow 'E06' '证据' "$ev\E06_client_text.txt" "$Cli\data\local\xml\ItemDB.china.txt" 'A' '名称与描述全文（8 个键）'
AddRow 'E07' '证据' "$ev\E07_ascii_negative.txt" '同一批 PE 的 ASCII vs WIDE 对照' 'A' '反证：ASCII 0 命中属预期，不能据此判定服务端不识别'
AddRow 'E08' '证据' "$ev\E08_client_binary.txt" "$Cli\Client.exe" 'A' '客户端二进制可读性=不可读，支撑 BLK-01'
AddRow 'E09' '证据' "$ev\E09_script_refs.txt" "$Srv\data\script\Event\Skill, Zhengzong\enternpc" 'A' '脚本层 0 引用；商城 L56/L57 售卖配置'
AddRow 'E10' '证据' "$ev\E10_townback_msgs.txt" "$Srv\data\local\code\skill.china.txt" 'A' 'townback 使用条件/过期/组队提示消息族'

AddRow 'S01' '脚本' "$Root\scripts\collect_evidence.ps1" '本轮编写' 'A' '证据采集（只读，可重跑）'
AddRow 'S02' '脚本' "$Root\scripts\make_manifest.ps1" '本轮编写' 'A' '清单与哈希生成'
AddRow 'S03' '脚本' "$Root\scripts\check.ps1" '本轮编写' 'A' '门禁自检（结构/哈希/口径）'
AddRow 'S04' '脚本' "$Root\scripts\selfcheck.ps1" '本轮编写' 'A' '独立复核（清单/日志/镜像一致性）'
AddRow 'S05' '脚本' "$Root\scripts\run_check.ps1" '本轮编写' 'A' '门禁执行器（两轮实测并生成 CHECK.log 与 SHA256SUMS）'

AddRow 'D01' '文档' "$Root\REPORT.md" '本轮编写' 'A' '调查结论与零变更声明'
AddRow 'D02' '文档' "$Root\CALL_CHAIN.md" '本轮编写' 'A' '使用调用链与代码位置'
AddRow 'D03' '文档' "$Root\ITEM_COMPARE.md" '本轮编写' 'A' '四件物品差异表'
AddRow 'D04' '文档' "$Root\TEST_BOUNDARY.md" '本轮编写' 'A' '静态/离线/实机边界'
AddRow 'D05' '文档' "$Root\BLOCKER_MATRIX.md" '本轮编写' 'A' '未确认事项矩阵'

$out = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
$csv = $rows | Select-Object id, type, path, sha256, size, src, level, note
($csv | ConvertTo-Csv -NoTypeInformation) -replace '"', '"' | Set-Content -LiteralPath $out -Encoding utf8
"WROTE $out  行数=$($rows.Count)"
$rows | ForEach-Object { "{0}  {1,10}  {2}  {3}" -f $_.id, $_.size, $_.sha256, $_.path }
