$ErrorActionPreference='Stop'
$ev='D:\G22_CENTER\07_Deploy\G22-463\evidence'
$prod='D:\G22_CENTER\01_Server\Production'
$out=New-Object System.Collections.Generic.List[string]
function W($s){ $script:out.Add($s); Write-Host $s }

W '===== 关键二进制位置 ====='
foreach($n in 'PleioneD.dll','GameSystemD64.dll','StandardD64.dll'){
  Get-ChildItem -LiteralPath $prod -Recurse -Filter $n -File -ErrorAction SilentlyContinue | ForEach-Object { W ('  ' + $_.FullName + '  ' + $_.Length) }
}
W ''
W '===== exe 清单（服务端主程序） ====='
Get-ChildItem -LiteralPath $prod -Recurse -Filter *.exe -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 1MB } | ForEach-Object { W ('  ' + $_.FullName + '  ' + $_.Length) }
W ''
W '===== UTF16 字符串上下文（NPC.xml / Production / ItemDropType / MabiAuction） ====='
$targets = @('NPC.xml','Production','ItemDropType','MabiAuction')
$bins = Get-ChildItem -LiteralPath $prod -Recurse -Include *.exe,*.dll -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 500KB -and $_.Length -lt 120MB }
foreach($b in $bins){
  $bytes=[IO.File]::ReadAllBytes($b.FullName)
  $uni=[Text.Encoding]::Unicode.GetString($bytes)
  $ascii=[Text.Encoding]::ASCII.GetString($bytes)
  foreach($t in $targets){
    foreach($pair in @(@('utf16',$uni),@('ascii',$ascii))){
      $txt=$pair[1]; $mode=$pair[0]
      $i=$txt.IndexOf($t)
      $n=0
      while($i -ge 0 -and $n -lt 3){
        $s=[Math]::Max(0,$i-60); $len=[Math]::Min(160,$txt.Length-$s)
        $ctx=$txt.Substring($s,$len) -replace "[^\u0020-\u007E]","."
        W ('  [' + $b.Name + '][' + $mode + '][' + $t + '] ...' + $ctx + '...')
        $n++
        $i=$txt.IndexOf($t,$i+1)
        if($n -ge 3){ break }
      }
    }
  }
}
[IO.File]::WriteAllLines((Join-Path $ev 'BINARY_STRINGS_READERS.txt'),$out,[Text.UTF8Encoding]::new($false))
Write-Host ('lines=' + $out.Count)
