Add-Type -AssemblyName System.Drawing
$script:errs=@()
function ReadDds($path){
  $b=[IO.File]::ReadAllBytes($path)
  $w=[BitConverter]::ToUInt32($b,16)
  $pitch=[BitConverter]::ToUInt32($b,20)
  $px=New-Object 'object[]' ($w*$w)
  $i=128
  if($pitch -eq 8192 -or ($w*$w*2) -eq ($b.Length-128)){
    for($k=0;$k -lt $w*$w;$k++){
      $v=[BitConverter]::ToUInt16($b,128+$k*2)
      $a=if(($v -band 0x8000) -ne 0){255}else{0}
      $r=[int]((($v -shr 10) -band 31)*255/31)
      $g=[int]((($v -shr 5) -band 31)*255/31)
      $bl=[int](($v -band 31)*255/31)
      $px[$k]=@($r,$g,$bl,$a)
    }
    return @{w=$w;px=$px;pitch=$pitch}
  }
  return $null
}
function DrawTile($g,$path,$ox,$oy,$size,$label){
  $d=ReadDds $path
  if($null -eq $d){
    $b=[IO.File]::ReadAllBytes($path)
    $g.FillRectangle((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255,120,30,30))),$ox,$oy,$size,$size)
    $f=New-Object System.Drawing.Font('Consolas',9)
    $g.DrawString('BAD', $f, [System.Drawing.Brushes]::White, $ox+2, $oy+$size/2-6)
    return $false
  }
  $scale=[math]::Max(1,[math]::Floor($size/$d.w))
  for($y=0;$y -lt ($d.w*$scale);$y++){
    for($x=0;$x -lt ($d.w*$scale);$x++){
      $p=$d.px[[math]::Floor($y/$scale)*$d.w+[math]::Floor($x/$scale)]
      if($p[3] -gt 0){ $g.FillRectangle((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255,$p[0],$p[1],$p[2]))),$ox+$x,$oy+$y,1,1) }
    }
  }
  return $true
}
$ids=@('33000','33001','33005','33009','270801','490061','730201','12331')
$UPD='D:\g22\_newshop\server\wwwroot\web\updates\data\gfx\gui\pet'
$MAS='D:\MabinogiPotato\data\gfx\gui\pet'
$tile=72
$W=$ids.Count*$tile
$H=$tile*2+46
$bmp=New-Object System.Drawing.Bitmap($W,$H)
$gr=[System.Drawing.Graphics]::FromImage($bmp)
$gr.Clear([System.Drawing.Color]::FromArgb(255,26,24,20))
$font=New-Object System.Drawing.Font('Consolas',10)
for($i=0;$i -lt $ids.Count;$i++){
  $n="pet_rebirth_icon_$($ids[$i]).dds"
  $gr.DrawString($ids[$i],$font,[System.Drawing.Brushes]::White,$i*$tile+4,4)
  $okU=DrawTile $gr (Join-Path $UPD $n) ($i*$tile) 26 $tile 1
  $okM=DrawTile $gr (Join-Path $MAS $n) ($i*$tile) (26+$tile) $tile 1
  if(-not $okU){ $script:errs += "线上不可解码: $n" }
  if(-not $okM){ $script:errs += "母本不可解码: $n" }
}
$gr.DrawString('上=线上 updates   下=发布母本',(New-Object System.Drawing.Font('Microsoft YaHei',9)),[System.Drawing.Brushes]::LightGray,4,26+$tile*2+2)
$out='D:\g22\_tools\_icon_compare_20261203.png'
$bmp.Save($out,[System.Drawing.Imaging.ImageFormat]::Png)
$gr.Dispose(); $bmp.Dispose()
Write-Output ("写出 $out")
$script:errs | ForEach-Object { Write-Output $_ }
