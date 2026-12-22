$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$entry = @'

## 56) 布局「改包没用」的第二种成因：同一份 XML 被下发/加载两遍（包内版 + data 散文件版），上层只盖住一半（1.2.91，2026-12-03）

- 现象：把包内 `appearancechangeframe.xml` 的 `SelectColorFrame` 从 330 缩到 214、网格从 305 缩到 185，玩家看到的是「上面 6 排自己缩了，下面又接出 4、5 排原版色块」，整体像没变。
- 根因：`Launcher\files.txt` 里**同时**有一条 `data/db/layout2/equipmentcollection/firstlayer/secondlayer/appearancechangeframe.xml|12504|3a2ffc1e…`（原版）。客户端 data 目录因此也有一份原版布局，游戏把包内版与 data 版**都绘制**在同一坐标；我们改的是包内版（画在上层），框一缩就露出下层原版的下半截。1.2.85 那次「改散文件没反应」实际是没推清单，和这条不是一回事。
- 修法：**同一份布局必须两处同源**——
  1. 包内条目（`patch_pack.build`，1.2.90 已做）；
  2. `updates\data\db\...\xxx.xml` 与母本 `D:\MabinogiPotato\data\db\...\xxx.xml` 的散文件，并同步改 `files.txt` 该行 size+sha256；
  3. 版本号 +1 重签，启动器才会把散文件重新拉下来覆盖客户端 data 目录。
- 校验：散文件放进 `补丁看板.txt`（清单/线上 updates/母本三方哈希比对），本次 5/5 通过。
- 教训：**玩家那边实际渲染的资源 = 包内副本 + data 目录副本叠加**，只要清单里有 `data/...` 条目，就存在两份；以后改这类布局先 `Select-String files.txt '文件名'`，有几条就必须同步几处。
'@
$enc = New-Object System.Text.UTF8Encoding($true)
$old = [System.IO.File]::ReadAllText($p, $enc)
[System.IO.File]::WriteAllText($p, $old + $entry, $enc)
'新长度=' + (Get-Item $p).Length