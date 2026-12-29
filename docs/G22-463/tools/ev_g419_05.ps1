# G22-463 ③④⑤ 取证：G419-05 尾分号 / itemdb 11 ID / Auction+Coordinator 三表
$ErrorActionPreference='Stop'
$ev='D:\G22_CENTER\07_Deploy\G22-463\evidence'
$prod='D:\G22_CENTER\01_Server\Production'

# ============ ③ G419-05 FieldQuestServer.xml 尾分号 ============
$L=New-Object System.Collections.Generic.List[string]
function W($s){ $script:L.Add($s); }
$fqs = Get-ChildItem -LiteralPath $prod -Recurse -Filter 'FieldQuestServer.xml' -File -ErrorAction SilentlyContinue
W '===== FieldQuestServer.xml 实例 ====='
foreach($f in $fqs){ W ("{0}  {1} B  {2}  mtime={3}" -f $f.FullName, $f.Length, (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash, $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')) }
$f0 = $fqs | Where-Object { $_.FullName -like '*GameServer64_ch1*' } | Select-Object -First 1
if($f0){
  $lines = [IO.File]::ReadAllLines($f0.FullName)
  W ''
  W '===== 属性值以分号结尾的行（正则 ;" 或 ;\s*"） ====='
  $n=0
  for($i=0;$i -lt $lines.Length;$i++){
    if($lines[$i] -match ';\s*"'){ $n++; W ("L{0}: {1}" -f ($i+1), $lines[$i].Trim()) }
  }
  W ("命中行数=$n / 总行数=" + $lines.Length)
}
W ''
W '===== 母本/归档区是否含该文件 ====='
$arc = Get-ChildItem -LiteralPath 'D:\G22_ORIGINAL_ARCHIVE' -Recurse -Filter 'FieldQuestServer.xml' -File -ErrorAction SilentlyContinue
if($arc){ foreach($a in $arc){ W ("{0}  {1} B  {2}" -f $a.FullName,$a.Length,(Get-FileHash -LiteralPath $a.FullName -Algorithm SHA256).Hash) } } else { W '归档区无 FieldQuestServer.xml' }
W ''
W '===== 生产全树 XML 中 ;" 形态出现频次（前 20 文件） ====='
$xmls = Get-ChildItem -LiteralPath $prod -Recurse -Include *.xml -File -ErrorAction SilentlyContinue
$rows=@()
foreach($x in $xmls){
  $c=0
  $sr=[IO.StreamReader]::new($x.FullName, $true)
  while(-not $sr.EndOfStream){ $ln=$sr.ReadLine(); if($ln -match ';\s*"'){ $c++ } }
  $sr.Close()
  if($c -gt 0){ $rows += [pscustomobject]@{File=$x.FullName; Hits=$c} }
}
$rows | Sort-Object Hits -Descending | Select-Object -First 20 | ForEach-Object { W ("{0}  hits={1}" -f $_.File,$_.Hits) }
W ('含尾分号形态的 XML 文件数=' + $rows.Count + ' / 扫描XML总数=' + $xmls.Count)
W ''
W '===== 日志中 FieldQuest 相关报错 ====='
$logs = Get-ChildItem -LiteralPath $prod -Recurse -Include *.log,*.txt,*.noti -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 20MB }
$hit=0
foreach($lg in $logs){
  try { $m = Select-String -LiteralPath $lg.FullName -Pattern 'FieldQuestServer' -ErrorAction SilentlyContinue } catch { continue }
  if($m){ $hit++; W ("{0}: {1} 行" -f $lg.FullName, $m.Count); $m | Select-Object -First 3 | ForEach-Object { W ("    " + $_.Line.Trim()) } }
}
W ("含 FieldQuestServer 字样的日志文件数=" + $hit)
[IO.File]::WriteAllLines((Join-Path $ev 'G419-05_ENGINE_EVIDENCE.txt'),$L,[Text.UTF8Encoding]::new($false))
Write-Host ('G419-05 evidence lines=' + $L.Count)
