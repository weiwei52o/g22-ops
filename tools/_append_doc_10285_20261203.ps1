$ErrorActionPreference='Stop'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$txt = @'

---

## 建角「试穿服装 / 类别1-3」压住发色色板：最终改为移出面板（1.2.85）

**结论**：这一处不是被"没点完成就恢复"，而是 1.2.31~1.2.38 六轮改的坐标本身没避开色板。

- 现象：建角窗口右侧发色色板（`appearancechangeframe.xml` 的 `SelectColorFrame`，`y="0" height="330"`）实际纵向占满右侧整条，色板下沿约在窗口 y≈470 以下；而 `newcharacter2renewal.xml` 里那三行字被摆在 `x=276 y=474 / 498 / 526`，正好落进色板内部。
- 一个关键坑：**这套控件即使写 `visible="false"`，客户端照样画。** 靠 visible 隐藏无效。
- 又一个坑：这两组控件**不在同一坐标系**。`$parent $innerHeight` 在本端解析成大约 520，用来推算色板下沿会算错，所以"色板 525 以下就安全"的判断是错的。
- 面板内也没有可放的空隙：色板下沿到「显示装备信息」只有约 35px，三行字（每行 22px）放不下；左侧空带宽只有约 60px。

**最终处理（CHG-20261203-045，版本 1.2.85）**：不再挪，直接把控件移出面板并缩到 1 像素——`PreviewTitle` / `PreviewFrame`（china 与 japan 两套）/ `PreviewButton1/2/3` 全部改为 `x=1000 y=1000 width=1 height=1`，控件名保留，`visible="false"` 保留。母本 `21432B`，sha256 `280b45888a12a1eee16811ad66389bb6c25eeec19c4a6dd81f9e580542a01efe`。

**发版记录**：清单条目改 21432 / `280b4588…`，`version.txt` → 1.2.85，`签名更新清单.ps1 -Version 1.2.85 -Write`（self-verify / launcher-pubkey 双 True，sig 344B）。线上实取 HTTP 200、21432B、哈希一致。

**防回归**：已登记进 `D:\g22\_tools\补丁看板.txt`，`校验补丁看板.ps1` 三方（清单/线上/母本）校验 3/3 通过。以后清单重建若把它写回原版，校验会直接 FAIL。

**教训**：建角这类"两组控件不同父坐标系"的位置问题，改坐标前必须先拿实机截图量，不能靠 XML 里的 `$parent` 表达式反推；`visible="false"` 不能当隐藏手段用。
'@
[IO.File]::AppendAllText($doc,$txt,(New-Object System.Text.UTF8Encoding($true)))
Write-Output ('知识档案: ' + (Get-Item -LiteralPath $doc).Length + 'B')
