# -*- coding: utf-8 -*-
# 按"昨天(_pet_icons_v2)萌系头像风格"补齐商城宠物卡 petcard_*.png（96x96）
# 用法: pwsh -File 生成宠物卡_20261202.ps1
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$srcDir  = 'D:\g22\_tools\_pet_cards_src'
$outDir  = 'D:\g22\_newshop\server\wwwroot\web\webshop\images\itemimg'
$tsv     = 'D:\g22\_audit\petcard_商品名_20261202.tsv'
$oldDir  = 'D:\g22\_tools\_pet_icons_v2'
if (-not (Test-Path -LiteralPath $srcDir)) { New-Item -ItemType Directory -Path $srcDir | Out-Null }

# 本轮新画 26 张（与昨天同风格：萌系头像/道具，白底，柔和厚涂）
$new = [ordered]@{
  bear      = 'https://aka.doubaocdn.com/s/wyA3RKHTaF'
  fox       = 'https://aka.doubaocdn.com/s/LO5no1Zg6o'
  wolf      = 'https://aka.doubaocdn.com/s/zYde6XhOqn'
  unicorn   = 'https://aka.doubaocdn.com/s/j03gBs1viL'
  dragon    = 'https://aka.doubaocdn.com/s/OLVHg0l9PR'
  sheep     = 'https://aka.doubaocdn.com/s/cVCnTSBZcJ'
  cat       = 'https://aka.doubaocdn.com/s/2ZgE5nvjhH'
  elephant  = 'https://aka.doubaocdn.com/s/V3fqwGeKtV'
  penguin   = 'https://aka.doubaocdn.com/s/gTUXDEibC3'
  cat2      = 'https://aka.doubaocdn.com/s/cdBvbUzzQS'
  bird      = 'https://aka.doubaocdn.com/s/FydBY7Hj7t'
  snake     = 'https://aka.doubaocdn.com/s/hmvxW1RkOI'
  pig       = 'https://aka.doubaocdn.com/s/x9gayiCnnd'
  cow       = 'https://aka.doubaocdn.com/s/bLXIwuDFDI'
  horse     = 'https://aka.doubaocdn.com/s/5xEJWzV8EC'
  tiger     = 'https://aka.doubaocdn.com/s/e27RY20opY'
  maid      = 'https://aka.doubaocdn.com/s/dSti7Ud1Kq'
  butler    = 'https://aka.doubaocdn.com/s/75iGccEvql'
  lizard    = 'https://aka.doubaocdn.com/s/MvrMv7p2S3'
  mouse     = 'https://aka.doubaocdn.com/s/jCtCfwAta4'
  monkey    = 'https://aka.doubaocdn.com/s/s8hUZjXvef'
  crab      = 'https://aka.doubaocdn.com/s/mOtF3ozfe4'
  carpet    = 'https://aka.doubaocdn.com/s/Hxjwn2S2AU'
  scooter   = 'https://aka.doubaocdn.com/s/BRnxxV47aC'
  cloud     = 'https://aka.doubaocdn.com/s/W2vt6KwkNq'
  chest     = 'https://aka.doubaocdn.com/s/BRibAhLf5q'
}

# 昨天已生成的同风格图（512x512 cut 版优先）
$old = @{
  dog='dog_cut.png'; owl='owl_cut.png'; skull='skull_cut.png'; golem='golem_cut.png'
  ghost='ghost_cut.png'; spider='spider_cut.png'; deer='deer_cut.png'; goblin='goblin_cut.png'
  sword='sword_cut.png'; unknown='unknown.png'
}

# 1) 下载新图
foreach ($k in $new.Keys) {
  $p = Join-Path $srcDir "$k.png"
  if (Test-Path -LiteralPath $p) { continue }
  try {
    Invoke-WebRequest -Uri $new[$k] -OutFile $p -TimeoutSec 120 -UseBasicParsing
    "下载 $k -> $((Get-Item -LiteralPath $p).Length)B"
  } catch { "下载失败 $k : $($_.Exception.Message)" }
}

# 2) 名称 -> 图案 分类（顺序即优先级）
function Get-Cat([string]$n) {
  if ($n -match '执事|威廉') { return 'butler' }
  if ($n -match '女仆|猫女|伙伴|狄娜希|精灵|拉姆|雷姆|拉格琳') { return 'maid' }
  if ($n -match '梦魇|珀加索斯|珀尔修斯|赤兔|金鬃') { return 'horse' }
  if ($n -match '骨龙|龙') { return 'dragon' }
  if ($n -match '独角兽') { return 'unicorn' }
  if ($n -match '蜘蛛') { return 'spider' }
  if ($n -match '猫头鹰') { return 'owl' }
  if ($n -match '幽灵|僵尸|南瓜') { return 'ghost' }
  if ($n -match '摩托|机车') { return 'scooter' }
  if ($n -match '小鬼') { return 'goblin' }
  if ($n -match '宝箱') { return 'chest' }
  if ($n -match '摩托|机车') { return 'scooter' }
  if ($n -match '云') { return 'cloud' }
  if ($n -match '魔毯|飞毯|光轮|彗星|横扫') { return 'carpet' }
  if ($n -match '光羽|鸟|鹈鹕|鸵鸟|乌鸦|鹰|鹫|凤凰|大鹏|知更|翠鸟|科鸣') { return 'bird' }
  if ($n -match '独角|角鹿|鹿') { return 'deer' }
  if ($n -match '蟹') { return 'crab' }
  if ($n -match '蛇') { return 'snake' }
  if ($n -match '蜥蜴') { return 'lizard' }
  if ($n -match '猪') { return 'pig' }
  if ($n -match '牛') { return 'cow' }
  if ($n -match '虎|豹') { return 'tiger' }
  if ($n -match '猕猴|猴') { return 'monkey' }
  if ($n -match '鼠') { return 'mouse' }
  if ($n -match '熊|熊猫') { return 'bear' }
  if ($n -match '狐狸|貂|雪貂') { return 'fox' }
  if ($n -match '狼') { return 'wolf' }
  if ($n -match '犬|狗|雪橇|柯利|萨摩|金多|踏雪|猎犬|海狗') { return 'dog' }
  if ($n -match '羊') { return 'sheep' }
  if ($n -match '猫') { return 'cat' }
  if ($n -match '象') { return 'elephant' }
  if ($n -match '企鹅') { return 'penguin' }
  return 'unknown'
}

# 猫类细分：布偶/长毛 -> cat2；其余 -> cat
function Pick-Art([string]$cat, [string]$name) {
  if ($cat -eq 'cat' -and $name -match '折耳|喜马拉雅|布偶|短毛|蓝猫') { return 'cat2' }
  return $cat
}

# 3) 统一缩放到 96x96 并写盘
function Save-Card([string]$src, [string]$dst) {
  $img = [Drawing.Image]::FromFile($src)
  try {
    $bmp = New-Object Drawing.Bitmap 96, 96
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.SmoothingMode = [Drawing.Drawing2D.SmoothingMode]::HighQuality
    # 白底（与原图一致，避免透明边）
    $g.Clear([Drawing.Color]::White)
    # 从原图中心取正方形，再缩放到 96x96（srcRect 必须用原图像素坐标）
    $side = [Math]::Min($img.Width, $img.Height)
    $sx = [int](($img.Width - $side) / 2); $sy = [int](($img.Height - $side) / 2)
    $g.DrawImage($img, (New-Object Drawing.Rectangle 0, 0, 96, 96), (New-Object Drawing.Rectangle $sx, $sy, $side, $side), [Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    $bmp.Save($dst, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
  } finally { $img.Dispose() }
}

$rows = Get-Content -LiteralPath $tsv -Encoding UTF8 | Where-Object { $_ -match 'petcard' } | ForEach-Object {
  $p = $_ -split "`t"
  if ($p.Count -ge 3) { [pscustomobject]@{ salecode = $p[0]; img = $p[1]; name = $p[2] } }
}
"商品行: $($rows.Count)"

$stat = @{}
$made = 0; $failed = @()
foreach ($r in $rows) {
  $cat = Pick-Art (Get-Cat $r.name) $r.name
  $src = $null
  if ($old.ContainsKey($cat)) {
    $cand = Join-Path $oldDir $old[$cat]
    if (Test-Path -LiteralPath $cand) { $src = $cand }
  }
  if (-not $src) {
    $cand = Join-Path $srcDir "$cat.png"
    if (Test-Path -LiteralPath $cand) { $src = $cand }
  }
  if (-not $src) { $failed += "$($r.salecode) $($r.name) -> $cat"; continue }
  Save-Card $src (Join-Path $outDir $r.img)
  $stat[$cat] = 1 + [int]$stat[$cat]
  $made++
}
"已生成: $made  失败: $($failed.Count)"
$failed | ForEach-Object { "FAIL $_" }
'---- 图案分布 ----'
$stat.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { "$($_.Key)`t$($_.Value)" }
