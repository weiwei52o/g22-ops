# G22-463 ④ itemdb D 版缺失 11 个 ID 逐条溯源
$ErrorActionPreference='Stop'
$ev='D:\G22_CENTER\07_Deploy\G22-463\evidence'
$prod='D:\G22_CENTER\01_Server\Production'
$dirs = @(
  @{G='A'; Path='GameServer64_ch1\data\db\itemdb.xml'},
  @{G='B'; Path='Coordinator64\data\db\itemdb.xml'},
  @{G='C'; Path='NpcClient_house\data\db\itemdb.xml'},
  @{G='D'; Path='LoginServer64\data\db\itemdb.xml'}
)
$sets=@{}
$meta=@{}
foreach($d in $dirs){
  $f=Join-Path $prod $d.Path
  $fi=Get-Item -LiteralPath $f
  $h=(Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash
  $sr=[IO.StreamReader]::new($f,$true)
  $set=New-Object 'System.Collections.Generic.HashSet[string]'
  $raw=New-Object System.Collections.Generic.List[string]
  while(-not $sr.EndOfStream){
    $ln=$sr.ReadLine()
    if($ln -match '<Mabi_Item\s+ID="(\d+)"'){ [void]$set.Add($Matches[1]); $raw.Add($ln) }
  }
  $sr.Close()
  $sets[$d.G]=$set
  $meta[$d.G]=[pscustomobject]@{Group=$d.G;File=$f;Bytes=$fi.Length;SHA256=$h;Mtime=$fi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss');Items=$raw.Count;Unique=$set.Count;Raw=$raw}
}
$missing = @($sets['A'] | Where-Object { -not $sets['D'].Contains($_) })
$extra   = @($sets['D'] | Where-Object { -not $sets['A'].Contains($_) })
Write-Host ('A唯一ID=' + $sets['A'].Count + ' D唯一ID=' + $sets['D'].Count + ' D缺=' + $missing.Count + ' D多=' + $extra.Count)
Write-Host ('D缺ID: ' + ($missing -join ','))

# 引用检索：脚本与 XML/数据库文本
$refRoots = @(
  (Join-Path $prod 'GameServer64_ch1\data\script'),
  (Join-Path $prod 'GameServer64_ch1\data\db'),
  (Join-Path $prod 'GameServer64_house\data\script')
)
$refHits = @{}
foreach($id in $missing){ $refHits[$id] = New-Object System.Collections.Generic.List[string] }

function Scan-Text($file){
  try{ $sr=[IO.StreamReader]::new($file,$true) }catch{ return }
  $ln=0
  while(-not $sr.EndOfStream){
    $line=$sr.ReadLine(); $ln++
    foreach($id in $script:missing){ if($line.Contains($id)){ $script:refHits[$id].Add(($file + ':' + $ln)) } }
  }
  $sr.Close()
}
foreach($r in $refRoots){
  if(-not (Test-Path -LiteralPath $r)){ continue }
  $files=Get-ChildItem -LiteralPath $r -Recurse -File -Include *.mint,*.xml,*.txt -ErrorAction SilentlyContinue
  foreach($f in $files){ Scan-Text $f.FullName }
}
# 商城/数据库（如有 sqlite，只读打开计数）
$dbHits=@{}
foreach($id in $missing){ $dbHits[$id]=0 }
$sqlite = Get-ChildItem -LiteralPath 'D:\G22_CENTER' -Recurse -Include *.db,*.sqlite,*.sqlite3 -File -ErrorAction SilentlyContinue
Write-Host ('sqlite文件数=' + @($sqlite).Count)
foreach($s in $sqlite){
  $bytes=[IO.File]::ReadAllBytes($s.FullName)
  $txt=[Text.Encoding]::ASCII.GetString($bytes)
  foreach($id in $missing){ if($txt.Contains($id)){ $dbHits[$id]++ } }
}

$rows=@()
foreach($id in ($missing | Sort-Object {[int]$_})){
  $aDef = ($meta['A'].Raw | Where-Object { $_ -match ('<Mabi_Item\s+ID="' + $id + '"') } | Select-Object -First 1)
  $name0 = ''
  if($aDef -and $aDef -match 'Text_Name0="([^"]*)"'){ $name0=$Matches[1] }
  $cls = ''
  if($aDef -and $aDef -match 'Text_Class1="([^"]*)"'){ $cls=$Matches[1] }
  $rows += [pscustomobject]@{
    ID=$id; Name0=$name0; Class1=$cls
    InA=[bool]$sets['A'].Contains($id); InB=[bool]$sets['B'].Contains($id); InC=[bool]$sets['C'].Contains($id); InD=[bool]$sets['D'].Contains($id)
    RefCount=$refHits[$id].Count
    RefSamples=(($refHits[$id] | Select-Object -First 3) -join ' | ')
    DbFileHits=$dbHits[$id]
  }
}
$rows | Export-Csv -LiteralPath (Join-Path $ev 'ITEMDB_11_IDS.csv') -NoTypeInformation -Encoding UTF8
$rows | Format-Table -AutoSize | Out-String -Width 400

# 保护 ID 校验
$prot='50100950','60010031','92392','92393','92394','92395','92396','93848'
Write-Host '===== 保护 ID 四版存在性 ====='
$pr=@()
foreach($p in $prot){
  $pr += [pscustomobject]@{ID=$p; A=[bool]$sets['A'].Contains($p); B=[bool]$sets['B'].Contains($p); C=[bool]$sets['C'].Contains($p); D=[bool]$sets['D'].Contains($p)}
}
$pr | Format-Table -AutoSize | Out-String -Width 120
$pr | Export-Csv -LiteralPath (Join-Path $ev 'ITEMDB_PROTECTED_IDS.csv') -NoTypeInformation -Encoding UTF8

$metaRows = foreach($k in @('A','B','C','D')){ $meta[$k] | Select-Object Group,File,Bytes,SHA256,Mtime,Items,Unique }
$metaRows | Export-Csv -LiteralPath (Join-Path $ev 'ITEMDB_4VERSIONS.csv') -NoTypeInformation -Encoding UTF8
$metaRows | Format-Table -AutoSize | Out-String -Width 300
