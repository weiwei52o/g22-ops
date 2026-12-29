# G22-464 collect_misc : 语义/二进制/道具属性证据（全只读）
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$ev   = 'D:\G22_CENTER\07_Deploy\G22-464\evidence'
$gs   = "$prod\GameServer64_ch1"
$dataRoot = "$gs\data"

function Dec([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3) }
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2) }
  return [Text.Encoding]::UTF8.GetString($b)
}

# ---------- 1) RemoveItemCls / IsNull 统计 ----------
$files = Get-ChildItem -Path $dataRoot -Recurse -Include *.mint -File
$single = 0; $dual = 0; $dualRet = 0; $isnull = 0; $isvalid = 0
$allComment = New-Object System.Collections.Generic.List[string]
$dualSamples = New-Object System.Collections.Generic.List[string]
$stackSingle = New-Object System.Collections.Generic.List[string]
foreach ($f in $files) {
  $t = Dec $f.FullName
  foreach ($m in [regex]::Matches($t,'RemoveItemCls\s*\(([^)]*)\)')) {
    if ($m.Groups[1].Value -match ',') { $dual++ } else { $single++ }
  }
  foreach ($m in [regex]::Matches($t,'[^\r\n]*RemoveItemCls\s*\([^)]*,[^)]*\)[^\r\n]*')) {
    if ($m.Value -match '(int|dword|bool)\s+\w+\s*=' -or $m.Value -match 'if\s*\(') {
      $dualRet++
      if ($dualSamples.Count -lt 25) { $dualSamples.Add($f.Name + ' :: ' + ($m.Value.Trim() -replace '\s+',' ')) }
    }
  }
  foreach ($m in [regex]::Matches($t,'[^\r\n]*RemoveItemCls\(\s*\d+\s*\)\s*;[^\r\n]*')) {
    if ($m.Value -match '모두|전부|전체') { if ($allComment.Count -lt 30) { $allComment.Add($f.Name + ' :: ' + ($m.Value.Trim() -replace '\s+',' ')) } }
  }
  $isnull += ([regex]::Matches($t,'\.IsNull\s*\(\s*\)')).Count
  $isvalid += ([regex]::Matches($t,'\.IsValid\s*\(\s*\)')).Count
}

# ---------- 2) 二进制签名 ----------
$sig = New-Object System.Collections.Generic.List[string]
foreach ($dll in @("$gs\SkillD64.dll", "$gs\StandardD64.dll")) {
  $a = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($dll))
  foreach ($m in [regex]::Matches($a,'\?stdapi_RemoveItemCls@[^\x00]{0,200}')) {
    $sig.Add(([IO.Path]::GetFileName($dll)) + ' :: ' + ($m.Value -replace '[^\x20-\x7E]','|'))
  }
  $sig.Add(([IO.Path]::GetFileName($dll)) + ' :: RemoveItemCls 出现次数=' + ([regex]::Matches($a,'RemoveItemCls')).Count)
}

# ---------- 3) ItemDropType / CItemDropMgr 使用者 ----------
$binLines = New-Object System.Collections.Generic.List[string]
$dirs = @('GameServer64_ch1','Coordinator64','AuctionServer','LoginServer64')
foreach ($d in $dirs) {
  $binLines.Add("===== $d")
  Get-ChildItem -LiteralPath (Join-Path $prod $d) -File | Where-Object { $_.Extension -in '.dll','.exe' } | ForEach-Object {
    $a = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($_.FullName))
    $c1 = ([regex]::Matches($a,'ItemDropMgr')).Count
    $c2 = ([regex]::Matches($a,'ItemDropType')).Count
    $c3 = ([regex]::Matches($a,'GameSystemD64')).Count
    if ($c1 + $c2 + $c3 -gt 0) { $binLines.Add(("  {0}  ItemDropMgr={1} ItemDropType={2} GameSystemD64={3}  bytes={4}" -f $_.Name,$c1,$c2,$c3,$_.Length)) }
  }
  $binLines.Add("  -- 目录内 GameSystemD64.dll 存在 = " + (Test-Path -LiteralPath (Join-Path $prod "$d\GameSystemD64.dll")))
}
$binLines.Add("")
$binLines.Add("CItemDropMgr 符号样本（StandardD64.dll，定义方）:")
$aStd = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes("$gs\StandardD64.dll"))
$i = 0
foreach ($m in [regex]::Matches($aStd,'\?[^\x00]{0,40}?CItemDropMgr@[^\x00]{0,120}')) { if ($i -lt 8) { $binLines.Add('  ' + ($m.Value -replace '[^\x20-\x7E]','|')); $i++ } }
$binLines.Add("GameSystemD64.dll（GameServer 侧唯一使用者）符号样本:")
$aGs = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes("$gs\GameSystemD64.dll"))
$i = 0
foreach ($m in [regex]::Matches($aGs,'\?[^\x00]{0,40}?CItemDropMgr@[^\x00]{0,120}')) { if ($i -lt 8) { $binLines.Add('  ' + ($m.Value -replace '[^\x20-\x7E]','|')); $i++ } }

# ---------- 4) 关键道具属性 ----------
$idb = "$dataRoot\db\itemdb.xml"
$want = @('30000011','51070','40000041','40100013','40000042','50100950','60010031')
$props = @{}
$fs = [IO.File]::Open($idb,'Open','Read','ReadWrite'); $sr = New-Object IO.StreamReader($fs,[Text.Encoding]::UTF8)
while (($line = $sr.ReadLine()) -ne $null) {
  $m = [regex]::Match($line,'Mabi_Item ID="(\d+)"')
  if ($m.Success) {
    $id = $m.Groups[1].Value
    if ($want -contains $id -and -not $props.ContainsKey($id)) {
      $props[$id] = [pscustomobject]@{
        id = $id
        name = [regex]::Match($line,'Text_Name0="([^"]*)"').Groups[1].Value
        bundle_type = [regex]::Match($line,'Bundle_Type="([^"]*)"').Groups[1].Value
        bundle_max = [regex]::Match($line,'Bundle_Max="([^"]*)"').Groups[1].Value
        xsize = [regex]::Match($line,'Inv_XSize="([^"]*)"').Groups[1].Value
        ysize = [regex]::Match($line,'Inv_YSize="([^"]*)"').Groups[1].Value
        category = [regex]::Match($line,'Category="([^"]*)"').Groups[1].Value
      }
    }
  }
}
$sr.Close(); $fs.Close()
$props.Values | Sort-Object id | Export-Csv -Path "$ev\ITEMDB_KEY_PROPS.csv" -NoTypeInformation -Encoding UTF8

# ---------- 输出 ----------
$out = @()
$out += "# RemoveItemCls 语义与相关 API 证据（只读扫描）"
$out += "生成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$out += "扫描范围: $dataRoot 下 *.mint（递归）"
$out += ""
$out += "## 1. 调用形态统计"
$out += "mint 文件数 = $($files.Count)"
$out += "RemoveItemCls 单参调用 = $single"
$out += "RemoveItemCls 双参调用 = $dual"
$out += "双参且接收/判断返回值（赋值或 if 条件）= $dualRet"
$out += "item.IsNull() 调用 = $isnull"
$out += "item.IsValid() 调用 = $isvalid"
$out += ""
$out += '## 2. 单参调用的官方注释（说明作者意图为“全部删除”，但不等于证明运行时语义）'
$out += $allComment
$out += ""
$out += "## 3. 双参返回实扣数的样本（前 25 条）"
$out += $dualSamples
$out += ""
$out += "## 4. 二进制签名（count 为必需形参，脚本侧缺省值无法静态证明）"
$out += $sig
$out += ""
$out += "## 5. 是否存在按实例删除/按实例计数的 API"
$apiHits = 0
foreach ($f in $files) {
  $t = Dec $f.FullName
  $apiHits += ([regex]::Matches($t,'RemoveItem\(|DeleteItem|SetItemCount|GetItemCount|GetItemID|GetInstanceID')).Count
}
$out += "RemoveItem(/DeleteItem/SetItemCount/GetItemCount/GetItemID/GetInstanceID 合计命中 = $apiHits（0 表示库内无实例级删除、无数量设置 API）"
$out += ""
$out += "## 6. ItemDropType / CItemDropMgr 使用面（静态）"
$out += $binLines
$out += ""
$out += "## 7. 结论口径"
$out += "- 双参 RemoveItemCls(classId, count) 返回实扣数，在 $dualRet 处（宽松口径，含赋值与 if 条件）官方脚本中被用作条件判断，可作前置/后置核对依据。"
$out += '- 单参 RemoveItemCls(classId) 的删除数量（1 件 / 全部）无法由数据与静态二进制证明；官方注释中出现“모두 제거한다”（全部移除）用法，但注释不能代替语义。'
$out += "- 因此本次修订候选一律改用双参显式数量，彻底不依赖单参语义。"
[IO.File]::WriteAllLines("$ev\REMOVEITEMCLS_SEMANTICS.txt", $out, (New-Object Text.UTF8Encoding($false)))
$out | Select-Object -First 22 | ForEach-Object { Write-Host $_ }
Write-Host '...'
Write-Host ('apiHits=' + $apiHits)
