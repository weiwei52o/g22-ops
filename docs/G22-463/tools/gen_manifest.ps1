$ErrorActionPreference='Stop'
$root='D:\G22_CENTER\07_Deploy\G22-463'
function GetSHA($p){ (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }

# ---------- 1. 候选清单 ----------
$rows=New-Object System.Collections.Generic.List[object]
$map=@(
  @{srv='GameServer64_ch1'; rel='data\script\dungeon2\comReward.mint'; name='comReward.mint'; dir='ch1'; tag='P1-1'},
  @{srv='GameServer64_ch1'; rel='data\script\Event\prop_event.mint'; name='prop_event.mint'; dir='ch1'; tag='P1-2'},
  @{srv='GameServer64_house'; rel='data\script\dungeon2\comReward.mint'; name='comReward.mint'; dir='house'; tag='P1-1'},
  @{srv='GameServer64_house'; rel='data\script\Event\prop_event.mint'; name='prop_event.mint'; dir='house'; tag='P1-2'}
)
foreach($m in $map){
  $cand=Join-Path $root ("candidate\" + $m.dir + "\" + $m.name)
  $rb=Join-Path $root ("rollback\" + $m.dir + "\" + $m.name)
  $prod = if($m.dir -eq 'ch1'){'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\'} else {'D:\G22_CENTER\01_Server\Production\GameServer64_house\'}
  $prodPath=Join-Path $prod $m.rel
  $rows.Add([pscustomobject]@{
    Item=$m.tag; Server=$m.srv; RelPath=$m.rel;
    CandidateFile=('candidate\'+$m.dir+'\'+$m.name); CandidateBytes=(Get-Item -LiteralPath $cand).Length; CandidateSHA256=(GetSHA $cand);
    RollbackFile=('rollback\'+$m.dir+'\'+$m.name); RollbackSHA256=(GetSHA $rb);
    ProductionSHA256_Now=(GetSHA $prodPath);
    RollbackEqualsProduction=((GetSHA $rb) -eq (GetSHA $prodPath));
    DeployAuthorized='NO'; Note='候选件，本轮未部署'
  })
}
$rows | Export-Csv -LiteralPath (Join-Path $root 'P1_CANDIDATE_MANIFEST.csv') -NoTypeInformation -Encoding UTF8
Write-Host '=== P1_CANDIDATE_MANIFEST.csv ==='
$rows | Format-Table Item,Server,CandidateBytes,CandidateSHA256,RollbackEqualsProduction -AutoSize | Out-String -Width 200

# ---------- 2. 证据清单 ----------
$ev=Join-Path $root 'evidence'
$erows=New-Object System.Collections.Generic.List[object]
Get-ChildItem -LiteralPath $ev -File | Sort-Object Name | ForEach-Object {
  $erows.Add([pscustomobject]@{ File=('evidence\'+$_.Name); Bytes=$_.Length; SHA256=(GetSHA $_.FullName) })
}
$erows | Export-Csv -LiteralPath (Join-Path $root 'EVIDENCE_MANIFEST.csv') -NoTypeInformation -Encoding UTF8
Write-Host ('证据文件数=' + $erows.Count)

# ---------- 3. SHA256SUMS ----------
$all=Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Name -ne 'SHA256SUMS.txt' } | Sort-Object FullName
$lines=New-Object System.Collections.Generic.List[string]
foreach($f in $all){
  $rel=$f.FullName.Substring($root.Length+1)
  $lines.Add(((GetSHA $f.FullName) + '  ' + $rel))
}
[IO.File]::WriteAllLines((Join-Path $root 'SHA256SUMS.txt'),$lines,(New-Object Text.UTF8Encoding($false)))
Write-Host ('SHA256SUMS 条目=' + $lines.Count)

