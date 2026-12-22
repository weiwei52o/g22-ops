$ErrorActionPreference='Stop'
$doc='D:\g20s2\docs\G20魔改知识档案.md'
$stamp=Get-Date -Format 'yyyy-MM-dd HH:mm'
$text=@'

---

## 52) 建角「试穿服装 / 类别1-3」压发色色板：真正生效的位置是 470_SQ.pack（2026-12-03）

**结论（本次终于查实的根因）**
建角窗口（`db\layout2\newcharacter\renewal\newcharacter2renewal.xml`，根节点 `RebirthCharacterRenewal`）在客户端实际是从 **`package\470_SQ.pack`** 里读的。
改客户端目录下的散文件 `data\db\layout2\...\newcharacter2renewal.xml`，客户端的 UI 布局**不认**——这就是 12-01 到 12-03 反复「挪开一个压另一个 / 改了没反应」的真正原因：所有散文件版坐标改动都没进画面，玩家看到的始终是包内原版。

**证据链**
- `ijlxx.ini` 里有 `UseDataFolder=1`，但布局这一层仍以包内条目为准（pet 表散文件生效、layout 布局散文件不生效，两者行为不同，别再拿「散文件肯定生效」当前提）。
- 全 `db` 树里只有 `newcharacter2renewal.xml` 出现 `PreviewTitle/PreviewFrame/PreviewButton1-3`（`_LT[xml.layout.1440~1443]`、日本套 `1474~1476`），见面即此文件；包内原版坐标 `PreviewTitle x=288 y=355 w=120 h=25`、`PreviewFrame x=284 y=359 w=115 h=80`、按钮 `y=10/30/50 w=115 h=20`，正压在发色色板上。
- 包内条目头结构（`470_SQ.pack`，8412 条）：条目名 + 6×u32（`seed / 0 / offset / csize / usize / flag=1`）+ 40 字节时间戳；数据区 = `mt_crypt(zlib.compress(content), seed)`，`seed` 存包头里，`usize` 是解压后长度。
- 包头部 544 字节：`@512` 条目数、`@516` 索引长度、`@520` 空块、`@524` 数据区长度（改包时必须同步这个字段）。

**改法（本次落地做法，可复用）**
1. 母本散文件先改好（`D:\MabinogiPotato\data\db\layout2\...\newcharacter2renewal.xml`，本轮把三组控件改成 `x=1000 y=1000 width=1 height=1`、保留 `visible="false"`）。
2. 用 `py` + `D:\g22\_tools\pack_tools\patch_pack.py` 里的 `mt_crypt` 复刻压缩：`blob = mt_crypt(zlib.compress(content,9), seed)`。**raw 直接塞进去一定是坏数据**（客户端会去解压）。
3. 压缩后 2490B ≤ 原槽位 2539B，可**原地覆盖**（不扩容、不动包长最安全）：写数据 → 改条目头（`seed=1234567, offset=46350862, csize=2490, usize=21432, flag=1`）。
4. 复核必须做：重新读条目 → `mt_crypt` → `zlib.decompress` → 与磁盘 XML 比 SHA256（本轮 `一致=True`）。
5. 脚本：`D:\g22\_tools\_pack_fix_slot.py`（正事）、`_pack_inplace_layout.py`（第一版，踩坑记录见下）。

**踩过的坑**
- 第一版「追加到包尾」把包从 427013008 撑到 427034440，改头前脚本报错退出 → 数据追加了头没改；第二次重跑又追加一遍，包变 427055872，**多出 21432×2 字节孤儿**。后改成原地覆盖并把尾部截回 427013008（截之前先确认没有别的条目引用尾部：`max(off+csize)` 检查）。
- 追加版还犯了一个方向错误：条目头里当时已指向「追加区」，脚本按当前头原地写，结果写到了随后被截掉的区域。**必须以原始头（off=46350862 / csize=2539）为准**，回滚信息在 `_backups\20261203_194932\rollback_pack_entry.txt`。

**启动器这条线（这才是「莫名其妙写回去」的元凶）**
- `G22Launcher` 走 `files.txt` 清单：`package/*.pack` 用**体积**判新旧（`local==want` 才 skip，否则整包重下 427MB）。`470_SQ.pack` 清单标 427015722，本机实际 427013008 → 只要启动器跑一次就会判断「不一致」并重新下载原版，把包内任何改动冲掉。
- 本轮处理：**把 `package/470_SQ.pack` 这一行从 `files.txt` 移除**（1640→1639 行，178920B），版本提到 `1.2.86`，重签（`签名更新清单.ps1`，self-verify / launcher-pubkey 双 True）。这样启动器不再管这个包，包内补丁不会被拉回原版；代价是包不再有自动修复，新装机/坏包需要靠离线分卷包。
- 遗留：其他玩家机器上的包仍是原版，UI 补丁对他们不生效。要全员生效只有两条路——(a) 把改好的 427MB 包放上 `updates\package` 并改清单体积（全员下一版重下 427MB）；(b) 单独做一个小 pack 只放这一个条目并让客户端优先读（未验证）。

**回滚**
- 包：用 `_backups\20261203_194932\orig_entry_payload.bin`（原 2539B 压缩数据）+ `rollback_pack_entry.txt`（原 64B 条目头 hex）按上面第 3 步反向写回，`usize=21486`、原 `seed=240822`。
- 清单/版本：`files.txt.bak_packline_<时间>`、`files.txt.sig.bak_packline_<时间>` 覆盖回去，再 `签名更新清单.ps1 -Version 1.2.85 -Write`。

_（记录时间：__STAMP__，对应台账 CHG-20261203-046）_
'@
$text=$text.Replace('__STAMP__',$stamp)
$enc=New-Object System.Text.UTF8Encoding($true)
[IO.File]::AppendAllText($doc, $text, $enc)
Write-Output ('已追加，档案大小: ' + (Get-Item -LiteralPath $doc).Length + 'B')
