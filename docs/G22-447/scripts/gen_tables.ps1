# G22-447 表与清单生成（只读生产；输出 CSV 到 G22-447 根目录）
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\07_Deploy\G22-447'
$ev   = Join-Path $root 'evidence'
$prod = 'D:\G22_CENTER\01_Server\Production'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'

$cloudRows = Import-Csv -LiteralPath (Join-Path $ev 'E03_cloud_all_bats_recursive.csv') -Encoding utf8
$cloudMap = @{}
foreach($r in $cloudRows){ $cloudMap[$r.RelPath] = $r }
$baseRows = Import-Csv -LiteralPath (Join-Path $ev 'E01_cloud_baseline_Production_root.csv') -Encoding utf8
$baseMap = @{}
foreach($r in $baseRows){ $baseMap[$r.Name] = $r }

# ---------- 1) BAT_INVENTORY.csv ----------
$files = Get-ChildItem -LiteralPath $prod -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in '.bat','.cmd' } | Sort-Object FullName
$inv = @(); $i = 0
foreach($f in $files){
  $i++
  $rel = $f.FullName.Substring($prod.Length+1)
  $isRoot = ($f.DirectoryName -eq $prod)
  $isTrash = $rel -match '_trash_bat_'
  $cat = if($isRoot){'ROOT'} elseif($isTrash){'TRASH_MIGRATED'} else {'SUBDIR'}
  $ci = $cloudMap.ContainsKey($rel)
  $csize = if($ci){ $cloudMap[$rel].CloudSizeLatest } else { '' }
  $same = if($ci){ ([string]$f.Length -eq [string]$csize) } else { '' }
  $repoSame = ''
  if($isRoot){
    $rp = Join-Path (Join-Path $repo 'server_root') $f.Name
    if(Test-Path -LiteralPath $rp){ $repoSame = ((Get-FileHash -LiteralPath $rp -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash) }
  }
  $origin = switch($cat){
    'ROOT'      { 'G22-297/298 恢复回填（A级原件或B级路径重建）；E06 证明与仓库 server_root 同名件逐字节同哈希' }
    'SUBDIR'    { '随子目录原生在位；G22-296 §2 记录 29 支子目录 BAT 全程未受影响，本轮实测在位' }
    'TRASH_MIGRATED' { '2026-11-30 10:27:21 主动移入 _trash_bat 目录（MIGRATED）；原 mtime 保留 2026-11-27' }
  }
  $status = if($isTrash){'PRESENT_MIGRATED'} else {'PRESENT'}
  $inv += [pscustomobject]@{
    Seq=$i; RelPath=$rel; Category=$cat; Bytes=$f.Length
    SHA256=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    LastWriteTime=$f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    CloudIndexed=$ci; CloudSize_20261223_1601=$csize; SameSizeAsCloud=$same
    RepoSameNameSameHash=$repoSame
    OriginEvidence=$origin; Status=$status
  }
}
$inv | Export-Csv -LiteralPath (Join-Path $root 'BAT_INVENTORY.csv') -NoTypeInformation -Encoding utf8

# ---------- 2) MISSING_FILES.csv ----------
$miss = @(
 @{N='10_频道进度监视.bat';T='BAT';S='200';C='MIGRATED';Cand='04_Repository\g22-ops\server_root\_deprecated\10_频道进度监视.bat(176B) / 03_Project_Memory\_backups\20261130_npchouse_test\bat_pause_fix(178B) / …bat_nopause_20261130\…bat.bak(191B)';CSha='2B33BFC7C3A421EC71FFFA87506E6E36974ABD93411727CF24741E4566C80E76';Imp='不在 00_一键启动链上；仅单独双击 06_主频道_CH1.bat 手动起 CH1 时用于观察 8-10 分钟空窗期进度。缺失不影响 00_ 一键启停，也不影响任何服务进程运行。';R='中';Acc='若要回填：需同时完成 watch_ch01.ps1 落位（tools\watch_ch01.ps1→05_Tools\Scripts\_tools）+ 脚本内 $Log 指向 Production\GameServer64_ch1\Log + 10_ 回填生产，三件事成对执行且 1.4 秒级空窗验收；单独回填 bat 只会得到坏链';Gap='云端 200B 原件本机不存在（176/178/191B 三种旧版均差 17–24B，属迁移后内容改动，非路径替换可解释）；G22-330 决定“不纳入有效启动入口、未回填生产”，复活需另行授权';NS='维持 G22-330 退役结论；如确需进度监视，走“三件套成对回填”另行授权任务，不在本任务处理';H='仅登记，未移动、未恢复'},
 @{N='publish.zip';T='ZIP';S='84666394';C='CONFIRMED_DELETED';Cand='无本地副本（D:\G22_CENTER、D:\G22_ORIGINAL_ARCHIVE、D:\g22、D:\天翼云盘 四根全扫 0 命中）';CSha='';Imp='打包快照，非运行件；对应源目录 Production\publish 在位，可重新打包';R='低';Acc='如需归档：从源目录重新打包并登记 SHA256 即可，无需云端取件';Gap='云端是否仍保留 16:01 版本未验证（本机禁启云盘客户端）';NS='按需重新打包；不申请云端取件';H='仅登记'},
 @{N='wwwroot.zip';T='ZIP';S='61922171';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='同上，源目录 Production\wwwroot 在位';R='低';Acc='同上';Gap='同上';NS='按需重新打包';H='仅登记'},
 @{N='wwwroot1.zip';T='ZIP';S='62188557';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='同上（wwwroot 的另一份快照）';R='低';Acc='同上';Gap='同上';NS='按需重新打包';H='仅登记'},
 @{N='sqlbak最后备份.zip';T='ZIP';S='37561018';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='数据库历史备份快照，非运行件；当前数据库目录在位';R='中';Acc='如需保留历史备份价值：需云端取回原文，无法本地重建（内容不可推导）';Gap='云端原件未验证；本地无可重建来源';NS='登记为“不可本地重建的历史备份”，取件需另授权并经网页端导出';H='仅登记'},
 @{N='sqlbak空数据库.zip';T='ZIP';S='16534444';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='空库模板快照，非运行件';R='低';Acc='同 sqlbak最后备份.zip';Gap='同上';NS='登记；如需可依现有库结构另建模板';H='仅登记'},
 @{N='Redis-x64-3.2.100.zip';T='ZIP';S='5051433';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='第三方组件安装包，非运行件；解包目录 Production\Redis-x64-3.2.100 在位（含 start.bat）';R='低';Acc='如需归档：从在位目录反向打包';Gap='官方原始发行包内容与在位目录未必逐字节一致';NS='登记；重装场景另行取官方包';H='仅登记'},
 @{N='充值系统源码.zip';T='ZIP';S='5777642';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='源码快照，非运行件；对应源码目录在位';R='中';Acc='源码类不可无损重建：如需保留需云端取回';Gap='云端原件未验证';NS='登记；结论同 sqlbak';H='仅登记'},
 @{N='排行榜服务器代码.zip';T='ZIP';S='14208228';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='同上';R='中';Acc='同上';Gap='同上';NS='同上';H='仅登记'},
 @{N='新版登录器和源码 仿官方样式.zip';T='ZIP';S='26204968';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='同上';R='中';Acc='同上';Gap='同上';NS='同上';H='仅登记'},
 @{N='_bind_affinity.ps1.bak_npcsplit_20261206_2110';T='BAK';S='2752';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）；现役 _bind_affinity.ps1(6321B) 在位且与台账登记哈希一致';CSha='';Imp='历史备份副本，零运行影响';R='低';Acc='无需恢复；现役件已哈希核验';Gap='无';NS='接受缺失';H='仅登记'},
 @{N='_start_all.ps1.bak_20261208_login_first';T='BAK';S='5255';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='历史备份副本，零运行影响';R='低';Acc='同上';Gap='无';NS='接受缺失';H='仅登记'},
 @{N='_start_all.ps1.bak_npcsplit_20261206_2110';T='BAK';S='4686';C='CONFIRMED_DELETED';Cand='无本地副本（四根全扫 0 命中）';CSha='';Imp='同上';R='低';Acc='同上';Gap='无';NS='接受缺失';H='仅登记'}
)
$mf = @(); $j=0
foreach($m in $miss){
  $j++
  $base = $baseMap[$m.N]
  $mf += [pscustomobject]@{
    No=$j; FileName=$m.N; Type=$m.T; CloudSize_20261223_1601=$m.S; CloudIndexTime='2026-12-23 16:01:11~26'
    Presence='当前生产根目录不存在'
    Classification=$m.C
    PrimaryEvidence='云端索引 status=4 登记于 2026-12-23 16:01；2026-12-23 21:11:23 云盘全量扫描根目录已 0 文件；D 盘回收站无 $I/$R 对应记录；四根递归检索无移动目标'
    CandidateCopies=$m.Cand; BestCandidateSHA256=$m.CSha
    ServerImpact=$m.Imp; RiskLevel=$m.R; AcceptanceCondition=$m.Acc; MissingEvidence=$m.Gap; NextStep=$m.NS; HandlingThisRound=$m.H
  }
}
$mf | Export-Csv -LiteralPath (Join-Path $root 'MISSING_FILES.csv') -NoTypeInformation -Encoding utf8

# ---------- 3) ROOT_CAUSE_MATRIX.csv ----------
$rc = @(
 [pscustomobject]@{CauseID='C-01';Class='CONFIRMED_DELETED';Scope='Production 根目录 47 项中的 13 项至今未回填（1 BAT + 3 BAK + 9 ZIP）';Items='10_频道进度监视.bat / 3×.bak / 9×zip（详见 MISSING_FILES.csv）';Evidence='E01（云端 47 项，仅 12-23 16:01 单条快照）；E02（现况 34/47）；G22-296 §3/§5.4；G22-297 §2.3';Confirmed='16:01 存在并在索引内；21:11 全量扫描根目录为空；Production 根 mtime=21:05:00，落在 6 项进回收站窗口 21:04:37–21:05:15 内；无移动目标；无覆盖目标';Unconfirmed='删除发起者（USN readjournal 需管理员，本轮仍 Access denied）';Risk='中（仅 10_ 有功能含义，其余为快照/备份）';Boundary='本轮不恢复、不重建、不清理'},
 [pscustomobject]@{CauseID='C-02';Class='PRESENT_RESTORED';Scope='19/20 根 BAT 已回填并在位';Items='20 个根 BAT（含 10_ 之外全部）';Evidence='E06（20/20 与仓库 server_root 同哈希）；G22-297 §2.1/2.2；G22-298 §3；G22-330 §2';Confirmed='回填来源为仓库 server_root 旧路径版 + G22-278 路径归一；恢复前目标位置全为空位，无覆盖';Unconfirmed='B 级 15 支与云端 16:01 原文是否逐字节一致（云端无哈希，仅尺寸吻合）';Risk='低';Boundary='本轮仅哈希复核，未改动'},
 [pscustomobject]@{CauseID='C-03';Class='MIGRATED';Scope='1/20 根 BAT：10_频道进度监视.bat 有意退役';Items='10_频道进度监视.bat（176B，R100 rename）';Evidence='E04（commit 9a887b7 R100 server_root→server_root/_deprecated）；G22-330 §3.1；server_root/_deprecated/README.md';Confirmed='git mv 内容零改动；明确“未纳入有效启动入口、未回填生产”；云端 200B 原件本机不存在';Unconfirmed='云端 200B 原件内容（需网页端取件）';Risk='中（如日后回填需三件套成对）';Boundary='本轮不恢复、不执行 -FsUnlock、不启停服务'},
 [pscustomobject]@{CauseID='C-04';Class='MIGRATED';Scope='2 支子目录 BAT：_trash_bat 目录（不属缺失）';Items='启动_直连.bat(171B) / reset_client.bat(1019B)，_master\updates 与 wwwroot\web\updates 各一份';Evidence='E07（4 份同哈希、原 mtime 2026-11-27）；G22-296 §2 标注“已废弃”';Confirmed='目录名含时间戳 _trash_bat_20261130_102721 → 2026-11-30 10:27:21 批量归集；原 mtime 保留';Unconfirmed='发起脚本/工具：仓库 HEAD 仅 G22-296 报告 1 行命中，05_Tools 脚本 0 命中 → 发起者 UNKNOWN（分类仍为 MIGRATED，因目标位置与内容可证）';Risk='低';Boundary='不删除、不移动'},
 [pscustomobject]@{CauseID='C-05';Class='MOVED';Scope='全量搜寻：无 MOVED 证据';Items='13 项缺失件';Evidence='E07 + 四根（G22_CENTER / G22_ORIGINAL_ARCHIVE / g22 / 天翼云盘）按文件名递归检索';Confirmed='除 10_ 的旧版候选外，12 项在四根内 0 命中';Unconfirmed='—';Risk='—';Boundary='只读检索，未建索引库'},
 [pscustomobject]@{CauseID='C-06';Class='OVERWRITTEN';Scope='BAT 类：无 OVERWRITTEN 证据';Items='—';Evidence='G22-297 §3（恢复前 28 项目标位置全空位，无覆盖）；G22-298 §5（4 项目标位置全空位）';Confirmed='BAT 侧无覆盖事件';Unconfirmed='—';Risk='—';Boundary='—'},
 [pscustomobject]@{CauseID='C-07';Class='OVERWRITTEN';Scope='非 BAT 侧唯一覆盖事件：说明_手动开服顺序.txt';Items='说明_手动开服顺序.txt（3059B→3646B，2026-12-24 21:30:55）';Evidence='E01（两条快照 3059/3646）；G22-330 §3.2（按现行生产重写，SHA C7F40F7C…）';Confirmed='内容被有意重写替换，非缺失';Unconfirmed='—';Risk='低';Boundary='本轮不修改'},
 [pscustomobject]@{CauseID='C-08';Class='UNKNOWN';Scope='删除发起者与确切顺序';Items='2026-12-23 21:05 那次批量清空';Evidence='E09（USN readjournal Access denied；$RECYCLE.BIN\\S-1-5-18 现为空，File Not Found）；G22-296 §5.6';Confirmed='非回收站删除、非云盘同步删除、非移动到其他目录';Unconfirmed='发起进程/用户；确切删除顺序';Risk='中';Boundary='需管理员会话读 USN，本轮未获授权'}
)
$rc | Export-Csv -LiteralPath (Join-Path $root 'ROOT_CAUSE_MATRIX.csv') -NoTypeInformation -Encoding utf8

# ---------- 4) EVIDENCE_MANIFEST.csv ----------
$roles = @{
 'E01_cloud_baseline_Production_root.csv'='云端 12-23 16:01 根目录 47 项基线（python 只读查 syncComplete.db）'
 'E02_live_vs_cloud_47.csv'='47 项逐项现况复算（存在性/字节/哈希）'
 'E03_cloud_all_bats_recursive.csv'='云端递归 BAT 清单（50 路径）与现况比对'
 'E04_git_bat_history.txt'='仓库全历史 BAT 变更（commit/R100 rename）'
 'E05_git_deletion_scan.txt'='git log --diff-filter=D -- *.bat 删除提交扫描（0 条）'
 'E06_root20_vs_repo.csv'='20 根 BAT 与仓库 server_root 逐件哈希对账'
 'E07_trash_and_10_candidates.csv'='_trash_bat 4 份 + 10_ 全部本地候选副本哈希'
 'E08_protection_baseline.txt'='生产保护不变量与进程/身份实测'
 'E09_recycle_usn_attempt.txt'='回收站与 USN 只读尝试（权限结果）'
 'E10_cloud_db_hashes.csv'='云盘索引库副本哈希（证据源可追溯）'
 'E11_authority_docs_hashes.csv'='既有权威文档（296/297/298/330/326/416）哈希'
}
$man = @()
foreach($f in (Get-ChildItem -LiteralPath $ev -File | Sort-Object Name)){
  $man += [pscustomobject]@{ ID=[IO.Path]::GetFileNameWithoutExtension($f.Name).Split('_')[0]; Path=$f.FullName; Bytes=$f.Length; SHA256=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash; Role=$roles[$f.Name]; UsedFor='G22-447 只读调查取证' }
}
$man | Export-Csv -LiteralPath (Join-Path $root 'EVIDENCE_MANIFEST.csv') -NoTypeInformation -Encoding utf8

"INVENTORY rows=" + $inv.Count
"ROOT=" + ($inv | Where-Object Category -eq 'ROOT').Count + " SUBDIR=" + ($inv | Where-Object Category -eq 'SUBDIR').Count + " TRASH=" + ($inv | Where-Object Category -eq 'TRASH_MIGRATED').Count
"MISSING rows=" + $mf.Count
"ROOTCAUSE rows=" + $rc.Count
"MANIFEST rows=" + $man.Count
