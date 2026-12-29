# G22-456 ROLLBACK（逐项回滚）

- 修改前状态：`youyou.mint` = 13,896 B / SHA256 `8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2`
- 修改后状态：`youyou.mint` = 13,880 B / SHA256 `91377D4481A0B67B2F1CEA844562A4D73D52FA7D58B77E4793AA6660B8962FEF`
- 备份目录：`D:\G22_CENTER\03_Project_Memory\_backups\g22_456_20261229_110903\`
  - `youyou_ch1.mint` / `youyou_house.mint` / `youyou_newshop.mint` 三份，均 `8FC4DABA…FFCF2`，内含 `BACKUP_MANIFEST.txt`
- 铁律：**不 force、不 amend、不 rebase、不 reset --hard；不移动或覆盖任何既有 tag；修正用新提交 + 新 tag。** 回滚生产文件不使用 Git。

---

## R-01 全量回滚（把 4 行改动全部撤掉）

适用：发现新文案/新 Tab 名不合适，需要整体回到 G22-455 状态。

```powershell
$bk = 'D:\G22_CENTER\03_Project_Memory\_backups\g22_456_20261229_110903'
$dst = @(
  'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint',
  'D:\G22_CENTER\01_Server\Production\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint'
)
# 1) 回滚前先确认备份件完好
(Get-FileHash -LiteralPath "$bk\youyou_ch1.mint"   -Algorithm SHA256).Hash  # 必须 = 8FC4DABA…FFCF2
(Get-FileHash -LiteralPath "$bk\youyou_house.mint" -Algorithm SHA256).Hash  # 必须 = 8FC4DABA…FFCF2
# 2) 覆盖回现役（\g22\_newshop\server 是 Junction，会自动同体，不要单独写）
Copy-Item -LiteralPath "$bk\youyou_ch1.mint"   -Destination $dst[0] -Force
Copy-Item -LiteralPath "$bk\youyou_house.mint" -Destination $dst[1] -Force
# 3) 验证
foreach ($f in $dst) { (Get-Item $f).Length; (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash }
```

**验收**：两个文件各 13,896 B、SHA256 = `8FC4DABAF3D5F507F7D43A09535681BC7D2821D32E9C79B5BED8BDCB878FFCF2`、150 行、`内文点卷` 2 处、`回忆` 2 处（回到原状）。
**生效**：同样需下次开服加载（本轮不允许启停）。

## R-02 只回滚文案两行（保留「内文珍品」）

适用：只否定新文案，保留 Tab 改名。

```powershell
$f = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'  # 与 house 各做一次
$t = [IO.File]::ReadAllText($f, [Text.Encoding]::Unicode)
$t = $t.Replace('这里是骑士团留下的旧物间，我替他们看着。', '这里是骑士团过往的一段回忆。')
$t = $t.Replace('缺什么补给，跟我说一声就好。', '踏入其中，便能见到留在回忆里的同伴，接受他们留下的历练。')
[IO.File]::WriteAllText($f, $t, (New-Object Text.UnicodeEncoding($false, $true)))
```

**验收**：文件回到 13,896 B；`内文珍品` 仍 2 处；`回忆`/`踏入其中` 各回 1 处。

## R-03 只回滚 Tab 名（保留新文案）

```powershell
$f = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint'
$t = [IO.File]::ReadAllText($f, [Text.Encoding]::Unicode)
$t = $t.Replace('内文珍品', '内文点卷')     # 必须恰好替换 2 处
[IO.File]::WriteAllText($f, $t, (New-Object Text.UnicodeEncoding($false, $true)))
```

**验收**：`内文点卷` 2 处、`内文珍品` 0 处，字节 13,884；若只回滚此项，SHA 不会等于原值，属预期。

## R-04 客户端 Pack（本轮未改，无需回滚）

`470_SQ.pack` 只被只读打开（`FileShare::ReadWrite` 共享读，未写字节），包 SHA256 仍为 `126FE3C8E0140FF3D083E7551ED38B8BC0E3192903F17A66D6BBCADEF1FF016A`、体积 433,536,262 B。若复核发现该值变化 → 立即按 G22-322 从 `_master\updates\package\470_SQ.pack` 做整包比对，不得自行重压。

## R-05 商品（本轮未改，无需回滚）

75 条 `AddItemEx` 与修改前逐条一致（E06）；若发现任何商品行变化 → 说明有人在本轮之外改过，按 G22-455 R-00~R-08 处理，不要用本轮备份覆盖（本轮备份只保证这 4 行）。

## R-06 Git（交付记录回滚）

本轮只新增 `docs/G22-456/` 与一个提交；如需撤回审查材料，用**新提交**删除该目录并打新 tag，**禁止** `git reset --hard` 或强推。既有 tag（`g22-455-final`、`g22-455-final-r1` 及更早）不得移动。

## R-07 回滚后可复算性证据

见 `evidence\E09_rollback_replay.txt`：把备份件复制到 `%TEMP%` 沙箱、用同一支 `apply_fix.ps1` 重放，得到 `91377D44…62FEF`，与现役文件逐字节相同 → 证明「备份 + 本补丁 = 现役」，双向可逆。

---

## 回滚决策建议

| 现象 | 建议动作 |
|---|---|
| 实机发现新文案与幽幽人设不符 | R-02（保留 Tab 改名） |
| 实机发现 Tab 名不合适 | R-03（保留新文案） |
| 两者都不合适 / 需要完全回到 455 状态 | R-01 |
| 开服后 NPC 对话异常（如无按钮、商店打不开） | 立即 R-01 全量回滚，再查加载错误日志（需另授权） |
