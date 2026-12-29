# 校验口径差异 + 11 个 Box 条目定义原文 + Auction/Coordinator 三表取证
$ErrorActionPreference='Stop'
$ev='D:\G22_CENTER\07_Deploy\G22-463\evidence'
$prod='D:\G22_CENTER\01_Server\Production'
$out=New-Object System.Collections.Generic.List[string]
function W($s){ $script:out.Add($s); Write-Host $s }

# ---- 1. 宽松口径重算唯一 ID（属性顺序任意）----
$files=@(
 @{G='A';F=(Join-Path $prod 'GameServer64_ch1\data\db\itemdb.xml')},
 @{G='D';F=(Join-Path $prod 'LoginServer64\data\db\itemdb.xml')}
)
$loose=@{}
$inst=@{}
foreach($x in $files){
  $set=New-Object 'System.Collections.Generic.HashSet[string]'
  $cnt=0
  $sr=[IO.StreamReader]::new($x.F, $true)
  while(-not $sr.EndOfStream){
    $ln=$sr.ReadLine()
    if($ln -match '<Mabi_Item\b'){
      $cnt++
      $m=[regex]::Match($ln,'\bID\s*=\s*"(\d+)"')
      if($m.Success){ [void]$set.Add($m.Groups[1].Value) }
      else { W ('无ID属性行: ' + $ln.Substring(0,[Math]::Min(160,$ln.Length))) }
    }
  }
  $sr.Close()
  $loose[$x.G]=$set; $inst[$x.G]=$cnt
  W ('宽松口径 ' + $x.G + ': 实例=' + $cnt + ' 唯一ID=' + $set.Count)
}
$miss=@($loose['A'] | Where-Object { -not $loose['D'].Contains($_) } | Sort-Object {[int]$_})
W ('宽松口径 D 缺 ' + $miss.Count + ' 个: ' + ($miss -join ','))

# ---- 2. Box 条目定义原文 ----
W ''
W '===== 50100041 与相邻 50100040/50100052 定义原文（A 组） ====='
$sr=[IO.StreamReader]::new((Join-Path $prod 'GameServer64_ch1\data\db\itemdb.xml'), $true)
while(-not $sr.EndOfStream){
  $ln=$sr.ReadLine()
  if($ln -match '<Mabi_Item\b' -and ($ln -match '\bID="5010004[01]"' -or $ln -match '\bID="50100052"')){ W $ln.Trim() }
}
$sr.Close()

# ---- 3. Auction / Coordinator 三表 ----
W ''
W '===== NPC.xml / Production.xml / ItemDropType.xml 三端实例 ====='
$tables='NPC.xml','Production.xml','ItemDropType.xml','MabiAuctionCategory.xml','MabiAuctionSearchOption.xml'
foreach($t in $tables){
  W ('--- ' + $t + ' ---')
  $found=Get-ChildItem -LiteralPath $prod -Recurse -Filter $t -File -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notlike '*_verify*' -and $_.Length -gt 10000 }
  foreach($f in $found){
    W ('  ' + $f.FullName + '  ' + $f.Length + '  ' + (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash + '  ' + $f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
  }
}

# ---- 4. 二进制字符串：谁是读取方 ----
W ''
W '===== 可执行文件内是否出现这些表名（ASCII/UTF16） ====='
$exes=Get-ChildItem -LiteralPath $prod -Recurse -Include *.exe,*.dll -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -lt 80MB }
foreach($t in $tables){
  W ('--- ' + $t + ' ---')
  foreach($e in $exes){
    $bytes=[IO.File]::ReadAllBytes($e.FullName)
    $ascii=[Text.Encoding]::ASCII.GetString($bytes)
    $uni=[Text.Encoding]::Unicode.GetString($bytes)
    $a=$ascii.Contains($t); $u=$uni.Contains($t)
    if($a -or $u){ W ('  ' + $e.Name + '  ascii=' + $a + ' utf16=' + $u) }
  }
}
[IO.File]::WriteAllLines((Join-Path $ev 'AUCTION_COORD_READERS.txt'),$out,[Text.UTF8Encoding]::new($false))
Write-Host ('WROTE readers evidence lines=' + $out.Count)
