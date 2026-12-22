$ErrorActionPreference='Stop'
$p = 'D:\g20s2\docs\G20魔改知识档案.md'
$enc = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
$add = @'

## 发色调色板色块压字「又回来了」：更新清单被回退在起作用

**现象**：12-01 已修好的建角/换发色调色板（色块下移 5px），12-03 用户反馈又压住标题。

**真相**：客户端本地那份修复文件没丢，是启动器把它覆盖回去了。查线上状态：`web\updates\data\db\layout(2)\newcharacter\selectcolor.xml` 两份都是包内原版（sha `7df314f8`、`ColorList y=20`、mtime 12-01 15:46:51），`Launcher\files.txt` 两条也登记成原版哈希；只有发布母本 `D:\MabinogiPotato` 和 `_extract_client` 里还是修复版（sha `9050d8f4`、`y=25`）。启动器同步按清单逐条比哈希，本机是修复版、清单是原版 → 判定「哈希不符」→ 下载原版覆盖。

**为什么会回退**：12-02 重建过一次清单（`Launcher\files.txt.bak_regen_230110` 是最早的备份，里面已经是原版哈希），那次重建把 updates 的两份文件和清单条目换成了包内原版。12-01 15:57 发布时清单里是 `9050d8f4`，之后所有备份都不再出现这个哈希，说明就是那次重建抹掉的。

**处置（12-03 19:07）**：母本修复版重新拷进 updates 两个位置 → 复用 `发布增量_发色调色板_20261201.ps1 -Write` 重建 1637 条清单、两条改回 `9050d8f4`、版本 1.2.83→1.2.84、RSA 重签（双校验 True）。线上实取：version 1.2.84、两文件 1098B / `9050d8f4` / `y=25`、sig 344B。

**顺带查出的隐患**：当前 `files.txt` 与发布母本 `D:\MabinogiPotato` 比对，1637 条里 147 条哈希不一致（100+ 个 `pet_rebirth_icon_*.dds`、`data/db/urls.xml`、`PCCardDescription.china.txt`、`Race.china.txt`、`ijlxx.ini`、`G22Launcher.exe` 等），8 条母本缺文件。说明 12-02 的重建不只影响发色，可能把一批内容更新一起退回了旧版。以后要重建清单，必须以「线上 updates 实际文件 + 母本意图」为准逐条核对，不能直接拿包内原版或某个副本重算哈希；重建后要抽查几条最近的增量补丁是否还在。

**发版口径不变**：清单重建后仍要 `发布增量` 脚本自带的 5 位码点排序、裸行自检、版本递增、RSA 重签（self-verify + launcher-pubkey 双 True）；只改两条也必须重签，否则启动器拒更新。
'@
[System.IO.File]::WriteAllText($p, $txt + $add, $enc)
Write-Output ('doc: ' + (Get-Item $p).Length + 'B')
