$ErrorActionPreference='Stop'
$ev='D:\G22_CENTER\07_Deploy\G22-463\evidence'
$root='D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script'
$files=Get-ChildItem -LiteralPath $root -Recurse -Filter *.mint -File
$out=New-Object System.Collections.Generic.List[string]
function W($s){ $script:out.Add($s) }
W ('扫描文件数=' + $files.Count)
$apis='AddItemEx','AddItemWithEffect','AddItem','DoStript','RcvItemWithRewardView','RcvItem','RemoveItemCls'
$stat=@{}
foreach($a in $apis){ $stat[$a]=@{Total=0;Capture=0;Samples=New-Object System.Collections.Generic.List[string]} }
$rw=[pscustomobject]@{DostriptCmd=0; ApiParam=0; ApiSamples=New-Object System.Collections.Generic.List[string]}
$lockNew=New-Object System.Collections.Generic.List[string]
$guard=New-Object System.Collections.Generic.List[string]
$remInt=New-Object System.Collections.Generic.List[string] @()
$remIntSamples=New-Object System.Collections.Generic.List[string]
foreach($f in $files){
  $b=[IO.File]::ReadAllBytes($f.FullName)
  $t = if($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE){ [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2) }
       elseif($b.Length -ge 3 -and $b[0] -eq 0xEF){ [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3) }
       else { [Text.Encoding]::UTF8.GetString($b) }
  $lines=$t.Split([string[]]@("`r`n"),[StringSplitOptions]::None)
  for($i=0;$i -lt $lines.Count;$i++){
    $ln=$lines[$i]
    foreach($a in $apis){
      $idx=0
      while(($idx=$ln.IndexOf($a,$idx)) -ge 0){
        $stat[$a].Total++
        # 是否被赋值捕获（左侧出现 '=' 且 '=' 后紧跟 API）
        $before=$ln.Substring(0,$idx)
        if($before -match '=\s*$'){
          # 排除 == 比较
          if($before -notmatch '==\s*$'){ $stat[$a].Capture++; if($stat[$a].Samples.Count -lt 3){ $stat[$a].Samples.Add($f.Name+':'+($i+1)) } }
        }
        $idx += $a.Length
      }
    }
    foreach($m in [regex]::Matches($ln,'rewardview')){
      if($ln -match 'DoStript'){ $rw.DostriptCmd++ }
      elseif($ln -match '\.AddItemEx\(' ){ $rw.ApiParam++; if($rw.ApiSamples.Count -lt 3){ $rw.ApiSamples.Add($f.Name+':'+($i+1)+' :: '+$ln.Trim()) } }
    }
    if($ln -match 'AddItemEx\(`' -and $ln -match 'lock:'){ $lockNew.Add($f.Name+':'+($i+1)+' :: '+$ln.Trim()) }
    if($ln -match 'RemoveItemCls' -and $ln -match '=\s*\w+\.RemoveItemCls\('){ $remIntSamples.Add($f.Name+':'+($i+1)+' :: '+$ln.Trim()) }
  }
}
W ''
W '===== 各 API 调用/返回值捕获统计（大小写敏感，ch1 全库） ====='
foreach($a in $apis){ W ('  ' + $a.PadRight(24) + ' 调用=' + $stat[$a].Total + '  被赋值接收=' + $stat[$a].Capture + '  样本=' + (($stat[$a].Samples) -join ', ')) }
W ''
W ('===== rewardview 分布：DoStript 命令串内=' + $rw.DostriptCmd + '  AddItemEx 参数内=' + $rw.ApiParam + ' =====')
foreach($s in $rw.ApiSamples){ W ('  样本: ' + $s) }
W ''
W ('===== AddItemEx + lock: 反引号写法先例 ' + $lockNew.Count + ' 处 =====')
$lockNew | Select-Object -First 5 | ForEach-Object { W ('  ' + $_) }
W ''
W ('===== RemoveItemCls 返回值被接收（int 实扣）样本 ' + $remIntSamples.Count + ' 处 =====')
$remIntSamples | Select-Object -First 5 | ForEach-Object { W ('  ' + $_) }
W ''
W '===== jinjienpc.mint 330-360 行（30000011 先建后判空先例） ====='
$jn=Join-Path $root 'Zhengzong\jinjienpc.mint'
if(-not (Test-Path -LiteralPath $jn)){ $jn=(Get-ChildItem -LiteralPath $root -Recurse -Filter jinjienpc.mint -File | Select-Object -First 1).FullName }
$jb=[IO.File]::ReadAllBytes($jn)
$jt = if($jb[0] -eq 0xFF -and $jb[1] -eq 0xFE){ [Text.Encoding]::Unicode.GetString($jb,2,$jb.Length-2) } else { [Text.Encoding]::UTF8.GetString($jb,3,$jb.Length-3) }
$jl=$jt.Split([string[]]@("`r`n"),[StringSplitOptions]::None)
for($i=329;$i -lt [Math]::Min(362,$jl.Count);$i++){ W (('  ' + ($i+1) + ': ') + ($jl[$i] -replace "`t",'    ')) }
[IO.File]::WriteAllLines((Join-Path $ev 'P1_API_EVIDENCE_raw.txt'),$out,[Text.UTF8Encoding]::new($false))
Write-Host ('lines=' + $out.Count)
$out | ForEach-Object { Write-Host $_ }
