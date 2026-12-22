$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$entry = @'

## 54) 建角色板不是只能「藏」，也能缩：色板 330→225，试穿/类别1-3 改放到色板下方（1.2.89，2026-12-03）

- 结论：把控件设成 `x=1000 y=1000 w=1 h=1` 只能让「试穿 / 类别1 / 类别2 / 类别3」整块消失，属于遮丑。真要保留功能又要不压字，正确做法是**改色板自身布局**，在色板框内部腾位置。
- 落点：`package\470_SQ.pack` 内 `db\layout2\equipmentcollection\firstlayer\secondlayer\appearancechangeframe.xml`（12504B，条目 off=46090904、csize=1662、usize=12504，`mt_crypt+zlib`）。
- 改法（两处，都是字符串级、UTF-16LE 带 BOM 原样写回）：
  1. `SelectColorFrame`（140×330，含 `ColorTag` + `SelectColorBox` + `OddEyeColorButton`）里把 `SelectColorBox height="[$parent $innerHeight]"` 改成固定 `height="225"`（约 7 行 25px 色块，滚动条不变），色板下沿从 ~330 缩到 250 附近，空出约 105px。
  2. 在 `SelectColorFrame` 收尾 `</Frame>` 之前插入四个控件，坐标相对色板框（天然对齐、不用猜窗口坐标映射）：
     - `PreviewTitle`（`_LT[xml.layout.1440]`）×10 y=228 w=120 h=22
     - `PreviewButton1/2/3`（`_LT[xml.layout.1441..1443]`）×10 y=252 / 276 / 300 w=120 h=22
- 同时**保留** `newcharacter2renewal.xml` 里那套已移出屏幕的控件（x=1000 y=1000 w=1 h=1，仍在包内 1.2.88 版），两处不冲突：旧的看不见，新的显示在色板下。
- 打包：`patch_pack.build(pk, 条目名, 新内容, 输出路径)` 会**整包重建**并重排所有 off、重写 `@512/@516/@524`；本次包 427013008→427012388B（新条目 csize 1662→1785，同时把原来 743B 的无索引空隙吃掉，属正常）。重建后必须跑全量条目解压校验（8412/8412，约 203 秒）。
- 上线：`updates\package\470_SQ.pack` 覆盖 + `files.txt` 改 `package/470_SQ.pack|427012388|e195fc71…` + `version.txt` 1.2.89 + 重签（sig 344B、self-verify True、launcher-pubkey True）。旧线上包备份 `470_SQ.pack.orig_20261203_203042`，清单备份 `files.txt.bak_acfpush_20261203_203048`。
- 注意：这份布局文件**同时被游戏内「外观变更 / 美容室」使用**（Tab 内容由代码按 `AppearanceChangeTab.xml` 的 tab 加载），缩色板会一起影响那边；目前用户只关心建角，若那边反馈异常需回滚或再单独处理。
- 另一个坑：该文件第 41 行 `__locale="!usa&!china&!taiwan"` 是原版就有的**未转义 `&`**，用 expat / ElementTree 校验必然报 `not well-formed: line 41 column 23`，**不代表文件坏了**；校验这类布局文件应改成脱标记的结构比对，别被这个报错误导。
'@
$enc = New-Object System.Text.UTF8Encoding($true)
$old = [System.IO.File]::ReadAllText($p, $enc)
[System.IO.File]::WriteAllText($p, $old + $entry, $enc)
'新长度=' + (Get-Item $p).Length