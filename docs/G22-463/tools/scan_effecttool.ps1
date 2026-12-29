# G22-463 ② effecttool::UpdateTool 取证
$ErrorActionPreference='Stop'
$out = 'D:\G22_CENTER\07_Deploy\G22-463\evidence\EFFECTTOOL_SCAN.txt'
$lines = New-Object System.Collections.Generic.List[string]
function W($s){ $script:lines.Add($s); Write-Host $s }

$prod='D:\G22_CENTER\01_Server\Production'
$ch1=Join-Path $prod 'GameServer64_ch1'
$p=Join-Path $ch1 'data\script\Zhengzong\itemnpc\effecttool.mint'
$b=[IO.File]::ReadAllBytes($p); $t=[Text.Encoding]::UTF8.GetString($b,3,$b.Length-3)
$f0=$t.IndexOf('item UpdateTool(')
$f1=$t.IndexOf('server void ', $f0+10)
if($f1 -lt 0){ $f1 = [Math]::Min($t.Length, $f0+4000) }
W '===== UpdateTool 函数原文（含制表符标记） ====='
W ($t.Substring($f0,$f1-$f0) -replace "`t",'<TAB>')
W ''
W '===== 调用点上下文（UpdateTool( 出现处） ====='
$idx=0
while($true){
  $k=$t.IndexOf('UpdateTool(', $idx)
  if($k -lt 0){ break }
  $s=[Math]::Max(0,$k-600); $e=[Math]::Min($t.Length,$k+600)
  W ("--- offset=$k ---")
  W ($t.Substring($s,$e-$s) -replace "`t",'<TAB>')
  $idx=$k+1
}
W ''
W '===== 全库 30000011 引用（ch1 .mint） ====='
$files=Get-ChildItem -LiteralPath (Join-Path $ch1 'data\script') -Recurse -Filter *.mint -File
$hits=0
foreach($f in $files){
  $bytes=[IO.File]::ReadAllBytes($f.FullName)
  $txt = if($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE){ [Text.Encoding]::Unicode.GetString($bytes,2,$bytes.Length-2) }
         elseif($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF){ [Text.Encoding]::UTF8.GetString($bytes,3,$bytes.Length-3) }
         else { [Text.Encoding]::UTF8.GetString($bytes) }
  if($txt.Contains('30000011')){
    $ls=$txt.Split([string[]]@("`r`n"),[StringSplitOptions]::None)
    for($i=0;$i -lt $ls.Count;$i++){
      if($ls[$i].Contains('30000011')){
        $hits++
        W ("[{0}] {1}:{2}: {3}" -f $hits,$f.Name,($i+1),$ls[$i].Trim())
      }
    }
  }
}
W ("30000011 命中行数=$hits")
W ''
W '===== itemdb 中 30000011 定义（ch1 server ItemDB） ====='
$idb=Get-ChildItem -LiteralPath (Join-Path $ch1 'data') -Recurse -Filter 'itemdb*.xml' -File -ErrorAction SilentlyContinue
foreach($x in $idb){ W ("itemdb文件: " + $x.FullName + "  " + $x.Length) }
[IO.File]::WriteAllLines($out,$lines,[Text.UTF8Encoding]::new($false))
Write-Host ("WROTE " + $out + " lines=" + $lines.Count)
