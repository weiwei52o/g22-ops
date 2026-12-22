<#
  _pack_read.ps1 —— 纯 PowerShell 的 G22 pack 读取器（无需 python）
  格式依据 _dump_pack_entry.py / pack_tools\patch_pack.py：
    头 544 字节：'PACK' + fmt + ver + fcount + 8 + 8 + [32..512 保留]
                 @512 list_count, list_len, blank_len, data_len
    条目表（紧跟头，长度 list_len）：nt(1) + 名字(变长) + seed,zero,off,csize,usize,flag(各4) + 时间戳40
    数据区：data_start = 544 + list_len；条目数据 = data_start + off，长度 csize
    解密：MT19937(seed = ((seed<<7) ^ 0xA9C36DE1) & 0xFFFFFFFF) 逐字节 XOR 低 8 位
    解压：zlib（跳 2 字节头 + DeflateStream）
  MT 已用标准向量校验：seed=5489 → 3499211612, 581869302, 3890346734, 3586334585
  用法：
    -File _pack_read.ps1 -Pack <pack> -List [-Entry 关键字]
    -File _pack_read.ps1 -Pack <pack> -Entry <内部路径> -Out <输出文件>
#>
param(
  [Parameter(Mandatory=$true)][string]$Pack,
  [string]$Entry,
  [string]$Out,
  [switch]$List
)
$ErrorActionPreference='Stop'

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
  $mt=MT-Seed $rawSeed
  MT-Twist $mt
  $out=New-Object byte[] $buf.Length
  $pos=0; $idx=0
  while($pos -lt $buf.Length){
    if($idx -ge $N){ MT-Twist $mt; $idx=0 }
    [uint64]$k=MT-Temper ([uint64]$mt[$idx])
    $out[$pos]=[byte]($buf[$pos] -bxor [byte]($k -band 0xFF))
    $pos++; $idx++
  }
  return ,$out
}
function Inflate-Zlib([byte[]]$raw){
  $ms=New-Object IO.MemoryStream(,$raw)
  $null=$ms.Seek(2,[IO.SeekOrigin]::Begin)
  $ds=New-Object IO.Compression.DeflateStream($ms,[IO.Compression.CompressionMode]::Decompress)
  $os=New-Object IO.MemoryStream
  $ds.CopyTo($os)
  $ds.Dispose(); $ms.Dispose()
  return ,$os.ToArray()
}
function Read-PackIndex([string]$path){
  $fs=[IO.File]::OpenRead($path)
  $hdr=New-Object byte[] 544
  $null=$fs.Read($hdr,0,544)
  if([Text.Encoding]::ASCII.GetString($hdr,0,4) -ne 'PACK'){ throw '不是 PACK 文件' }
  $listCount=[BitConverter]::ToInt32($hdr,512)
  $listLen=[BitConverter]::ToInt32($hdr,516)
  $lb=New-Object byte[] $listLen
  $null=$fs.Read($lb,0,$listLen)
  $fs.Close()
  $p=0; $ents=New-Object System.Collections.ArrayList
  for($e=0;$e -lt $listCount;$e++){
    $nt=$lb[$p]; $p++
    if($nt -le 3){
      $size=0x10*($nt+1); $raw=$lb[$p..($p+$size-2)]; $p+=$size-1
    } elseif($nt -eq 4){
      $raw=$lb[$p..($p+0x5E)]; $p+=0x5F
    } elseif($nt -eq 5){
      $size=[BitConverter]::ToInt32($lb,$p); $p+=4
      $raw=$lb[$p..($p+$size-1)]; $p+=$size
    } else { throw "未知名字类型 $nt" }
    $nb=$raw
    $z=[Array]::IndexOf($nb,[byte]0); if($z -ge 0){ $nb=$nb[0..($z-1)] }
    $name=[Text.Encoding]::UTF8.GetString($nb)
    $seed =[BitConverter]::ToUInt32($lb,$p)
    $off  =[BitConverter]::ToUInt32($lb,$p+8)
    $csize=[BitConverter]::ToUInt32($lb,$p+12)
    $usize=[BitConverter]::ToUInt32($lb,$p+16)
    $flag =[BitConverter]::ToUInt32($lb,$p+20)
    $p+=24+40
    [void]$ents.Add([pscustomobject]@{Name=$name;Seed=$seed;Off=$off;Csize=$csize;Usize=$usize;Flag=$flag})
  }
  return [pscustomobject]@{Entries=$ents;ListLen=$listLen;DataStart=(544+$listLen)}
}

$idx=Read-PackIndex $Pack
if($List){
  "条目数: $($idx.Entries.Count)  数据区起点: 0x{0:X8}" -f $idx.DataStart
  if($Entry){ $idx.Entries | Where-Object { $_.Name -like "*$Entry*" } | Select-Object Name,Off,Csize,Usize,Flag | Format-Table -AutoSize }
  else { $idx.Entries | Select-Object Name,Usize | Format-Table -AutoSize }
  return
}
if(-not $Entry -or -not $Out){ throw '需要 -Entry 与 -Out' }
$t=$idx.Entries | Where-Object { $_.Name.Replace('/','\').ToLower() -eq $Entry.Replace('/','\').ToLower() } | Select-Object -First 1
if(-not $t){ throw "pack 内没有条目: $Entry" }
"命中: $($t.Name)  csize=$($t.Csize)  usize=$($t.Usize)  flag=$($t.Flag)"
$fs=[IO.File]::OpenRead($Pack)
$null=$fs.Seek([int64]$idx.DataStart + [int64]$t.Off,[IO.SeekOrigin]::Begin)
$raw=New-Object byte[] $t.Csize
$null=$fs.Read($raw,0,$t.Csize)
$fs.Close()
$plain=$null
try { $tmp=Inflate-Zlib $raw; if($tmp.Length -eq $t.Usize){ $plain=$tmp } } catch { }
if(-not $plain){
  $dec=MT-Crypt $raw $t.Seed
  $plain=Inflate-Zlib $dec
}
"解出 $($plain.Length) 字节（条目声明 $($t.Usize)）"
[IO.File]::WriteAllBytes($Out,$plain)
"已写入: $Out"