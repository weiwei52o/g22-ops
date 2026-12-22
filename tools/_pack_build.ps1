<#
  _pack_build.ps1 —— 纯 PowerShell 的 G22 pack 改造器（无需 python）
  能力：读取整包 → 替换指定条目的明文 → 重算 csize/usize/off → 输出新包（文件长度可变）
  格式与 _pack_read.ps1 完全对齐：
    头 544：'PACK' + fmt + ver + fcount + 8 + 8 + 保留；@512 list_count, list_len, blank_len, data_len
    条目表：nt(1)+名字(变长)+seed,zero,off,csize,usize,flag(各4)+时间戳40
    数据区：data_start = 544 + list_len
    存储：若原始条目是“裸 zlib”，就写裸 zlib；若是“MT 加密 + zlib”，就写加密版（保持原样）
  用法：
    -File _pack_build.ps1 -Pack <原包> -Out <新包> -Entry <内部路径> -InFile <新明文>
    -File _pack_build.ps1 -Pack <原包> -Out <新包> -VerifyOnly        # 原样重建，用于校验构建器无损
#>
param(
  [Parameter(Mandatory=$true)][string]$Pack,
  [Parameter(Mandatory=$true)][string]$Out,
  [string]$Entry,
  [string]$InFile,
  [switch]$VerifyOnly
)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression

$U32    =[uint64][Convert]::ToUInt32('FFFFFFFF',16)
$UPPER  =[uint64][Convert]::ToUInt32('80000000',16)
$LOWER  =[uint64][Convert]::ToUInt32('7FFFFFFF',16)
$MATRIX_A=[uint64][Convert]::ToUInt32('9908B0DF',16)
$MASK7  =[uint64][Convert]::ToUInt32('9D2C5680',16)
$MASK15 =[uint64][Convert]::ToUInt32('EFC60000',16)
$N=624; $M=397

function MT-Seed([uint32]$rawSeed){
  [uint64]$x=((([uint64]$rawSeed -shl 7) -bxor [uint64][Convert]::ToUInt32('A9C36DE1',16)) -band $U32)
  $mt=New-Object 'uint32[]' $N
  $mt[0]=[uint32]$x
  for($i=1;$i -lt $N;$i++){
    $x=(1812433253 * (($x -bxor ($x -shr 30)) -band $U32) + $i) -band $U32
    $mt[$i]=[uint32]$x
  }
  return ,$mt
}
function MT-Twist([uint32[]]$a){
  for($i=0;$i -lt $N;$i++){
    [uint64]$y=($a[$i] -band $UPPER) -bor ($a[($i+1)%$N] -band $LOWER)
    [uint64]$mv=0; if(($y -band 1) -ne 0){ $mv=$MATRIX_A }
    $a[$i]=[uint32]((($a[($i+$M)%$N] -bxor ($y -shr 1) -bxor $mv)) -band $U32)
  }
}
function MT-Temper([uint64]$y){
  $t=$y -bxor ($y -shr 11)
  $t=(($t -bxor (($t -shl 7) -band $MASK7)) -band $U32)
  $t=(($t -bxor (($t -shl 15) -band $MASK15)) -band $U32)
  return ($t -bxor ($t -shr 18))
}
function MT-Crypt([byte[]]$buf,[uint32]$rawSeed){
  $mt=MT-Seed $rawSeed; MT-Twist $mt
  $o=New-Object byte[] $buf.Length
  $pos=0; $idx=0
  while($pos -lt $buf.Length){
    if($idx -ge $N){ MT-Twist $mt; $idx=0 }
    [uint64]$k=MT-Temper ([uint64]$mt[$idx])
    $o[$pos]=[byte]($buf[$pos] -bxor [byte]($k -band 0xFF))
    $pos++; $idx++
  }
  return ,$o
}
function Inflate-Zlib([byte[]]$raw){
  $ms=New-Object IO.MemoryStream(,$raw)
  $null=$ms.Seek(2,[IO.SeekOrigin]::Begin)
  $ds=New-Object IO.Compression.DeflateStream($ms,[IO.Compression.CompressionMode]::Decompress)
  $os=New-Object IO.MemoryStream
  $ds.CopyTo($os); $ds.Dispose(); $ms.Dispose()
  return ,$os.ToArray()
}
function Deflate-Zlib([byte[]]$data){
  $ms=New-Object IO.MemoryStream
  $ms.WriteByte(0x78); $ms.WriteByte(0xDA)
  $ds=New-Object IO.Compression.DeflateStream($ms,[IO.Compression.CompressionMode]::Compress,$true)
  $ds.Write($data,0,$data.Length); $ds.Dispose()
  $a=1; $b=0
  foreach($x in $data){ $a=($a+$x)%65521; $b=($b+$a)%65521 }
  $ad=(($b -shl 16) -bor $a)
  $ms.WriteByte(($ad -shr 24) -band 0xFF); $ms.WriteByte(($ad -shr 16) -band 0xFF)
  $ms.WriteByte(($ad -shr 8) -band 0xFF);  $ms.WriteByte($ad -band 0xFF)
  $r=$ms.ToArray(); $ms.Dispose(); Write-Output (,$r)
}

$all=[IO.File]::ReadAllBytes($Pack)
$hdr=New-Object byte[] 544; [Array]::Copy($all,0,$hdr,0,544)
if([Text.Encoding]::ASCII.GetString($hdr,0,4) -ne 'PACK'){ throw '不是 PACK 文件' }
$listCount=[BitConverter]::ToInt32($hdr,512)
$listLen  =[BitConverter]::ToInt32($hdr,516)
$lb=New-Object byte[] $listLen; [Array]::Copy($all,544,$lb,0,$listLen)
$dataStart=544+$listLen

# 解析条目（记录字段在 list 中的偏移，便于原地改数值）
$recs=@(); $p=0
for($e=0;$e -lt $listCount;$e++){
  $nt=$lb[$p]; $p++
  if($nt -le 3){ $p += 0x10*($nt+1)-1 }
  elseif($nt -eq 4){ $p += 0x5F }
  elseif($nt -eq 5){ $sz=[BitConverter]::ToInt32($lb,$p); $p += 4+$sz }
  else { throw "未知名字类型 $nt" }
  $nbStart=$null
  $seed=[BitConverter]::ToUInt32($lb,$p)
  $off =[BitConverter]::ToUInt32($lb,$p+8)
  $cs  =[BitConverter]::ToUInt32($lb,$p+12)
  $us  =[BitConverter]::ToUInt32($lb,$p+16)
  $fl  =[BitConverter]::ToUInt32($lb,$p+20)
  $recs += [pscustomobject]@{Idx=$e;FieldPos=$p;Off=$off;Csize=$cs;Usize=$us;Seed=$seed;Flag=$fl}
  $p += 24+40
}

# 目标条目定位（名字从记录里取）
$targetIdx=-1
if($Entry -and -not $VerifyOnly){
  $p=0
  for($e=0;$e -lt $listCount;$e++){
    $nt=$lb[$p]; $p++
    $nameBytes=$null
    if($nt -le 3){ $sz=0x10*($nt+1); $nameBytes=$lb[$p..($p+$sz-2)]; $p+=$sz-1 }
    elseif($nt -eq 4){ $nameBytes=$lb[$p..($p+0x5E)]; $p+=0x5F }
    else { $sz=[BitConverter]::ToInt32($lb,$p); $p+=4; $nameBytes=$lb[$p..($p+$sz-1)]; $p+=$sz }
    $z=[Array]::IndexOf($nameBytes,[byte]0); if($z -ge 0){ $nameBytes=$nameBytes[0..($z-1)] }
    $nm=[Text.Encoding]::UTF8.GetString($nameBytes)
    if($nm.Replace('/','\').ToLower() -eq $Entry.Replace('/','\').ToLower()){ $targetIdx=$e; break }
    $p += 24+40
  }
  if($targetIdx -lt 0){ throw "pack 内没有条目: $Entry" }
}

$newPlain=$null
if($targetIdx -ge 0){ $newPlain=[IO.File]::ReadAllBytes($InFile) }

# 逐条目取出数据、必要处替换；保持原始条目之间的对齐填充（按 off 顺序遍历）
$order = 0..($listCount-1) | Sort-Object { $recs[$_].Off }
$dataOut=New-Object IO.MemoryStream
$origDataLen=[BitConverter]::ToUInt32($hdr,524)
$cursor=0
$newOffByEntry=@{}
foreach($e in $order){
  $r=$recs[$e]
  # 复制间隙（对齐/预留字节）原样
  if($r.Off -gt $cursor){
    $gapLen=[int]($r.Off-$cursor)
    $gap=New-Object byte[] $gapLen
    [Array]::Copy($all,($dataStart+[int64]$cursor),$gap,0,$gapLen)
    $dataOut.Write($gap,0,$gapLen)
  }
  $blob=New-Object byte[] $r.Csize
  [Array]::Copy($all,($dataStart+[int64]$r.Off),$blob,0,$r.Csize)
  if($e -eq $targetIdx){
    $encrypted=$false
    try { $t=Inflate-Zlib $blob; if($t.Length -ne $r.Usize){ $encrypted=$true } }
    catch { $encrypted=$true }
    $z=Deflate-Zlib $newPlain
    if($encrypted){ $z=MT-Crypt $z $r.Seed }
    $blob=$z
    $recs[$e].Csize=$blob.Length
    $recs[$e].Usize=$newPlain.Length
  }
  $newOffByEntry[$e]=[uint32]$dataOut.Position
  $dataOut.Write($blob,0,$blob.Length)
  $cursor=[int64]$r.Off + [int64]$r.Csize
}
if($origDataLen -gt $cursor){
  $tailLen=[int]($origDataLen-$cursor)
  $tail=New-Object byte[] $tailLen
  [Array]::Copy($all,($dataStart+[int64]$cursor),$tail,0,$tailLen)
  $dataOut.Write($tail,0,$tailLen)
}
$dataBytes=$dataOut.ToArray(); $dataOut.Dispose()

# 回填 list 内数值
for($e=0;$e -lt $listCount;$e++){
  $r=$recs[$e]; $pos=$r.FieldPos
  [Array]::Copy([BitConverter]::GetBytes([uint32]$newOffByEntry[$e]),0,$lb,$pos+8,4)
  [Array]::Copy([BitConverter]::GetBytes([uint32]$r.Csize),0,$lb,$pos+12,4)
  [Array]::Copy([BitConverter]::GetBytes([uint32]$r.Usize),0,$lb,$pos+16,4)
}
[Array]::Copy([BitConverter]::GetBytes([uint32]$dataBytes.Length),0,$hdr,524,4)

$fs=[IO.File]::Create($Out)
$fs.Write($hdr,0,544); $fs.Write($lb,0,$listLen); $fs.Write($dataBytes,0,$dataBytes.Length); $fs.Close()
"原包 $($all.Length) 字节 -> 新包 $((Get-Item $Out).Length) 字节"
if($targetIdx -ge 0){ "替换条目 idx=$targetIdx  新 csize=$($recs[$targetIdx].Csize)  新 usize=$($recs[$targetIdx].Usize)（原 csize=$((($recs[$targetIdx]).Csize))）" }
"data_len=$($dataBytes.Length)"
