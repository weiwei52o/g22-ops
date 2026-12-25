# G22-384 勘误记录（ERRATA_385R）

- 勘误编号：D-20261225-016（G22-385 登记）／本文件为执行落点
- 批准：用户 2026-12-25 明确批准「修正 G22-384 的错误结论」
- 范围：**只在 `GAPS.md §E` 与 `ISSUES.md P2` 追加勘误段落**；原报告正文、表格行、结论表述**一字未改**，未覆盖、未重写、未伪装成"从未出错"
- 生产：**零写入**；未部署；未启停任何服务；未改 G22-383

---

## 一、被撤销的结论

| 位置 | 原报告原文（保留原样） | 勘误结论 |
|---|---|---|
| `GAPS.md` §E 表第 1 行 | `\| 794013_ghostatcastle.mint \| 3 次引用 \| 794003_GhostAtCastle.mint \| 01-missing-mint-refs 第 8 行 + 目录实查 \|` | **撤销**："正确目标 = 794003_GhostAtCastle.mint" 错误 |
| `ISSUES.md` P2-6 | `\| P2-6 \| 引用断链 794013_ghostatcastle.mint → 应为 794003_GhostAtCastle.mint \| GAPS §E \| 794013 城堡副本后续段落空转 \| 低（改名即修） \|` | **撤销**目标结论；"断链存在/影响/难度低"三项不变 |

**正确目标：`794013_Final.mint`（本文件自身）。**

## 二、依据（E1 静态取证，可现场复核）

| 证据 | 内容 |
|---|---|
| 函数定义 | `794013_Final.mint` L88 `server void OnNpcDie`、L175 `OnKillMonster`、L214 `OnKillMonster2` |
| 已有正确自引用 | 同文件 L170 早已写成 `794013_Final.mint::OnKillMonster` |
| 反证 | `794003_GhostAtCastle.mint`（29,864 B，ch1/house 各一份）内部 L107/179/183 只做 `794003_GhostAtCastle.mint::…` 自我引用，**不定义 `OnNpcDie`**；按其改会指向不存在的函数 |
| 错误成因 | 仅凭"文件名相近 + 3→0 像截断"推目标 = 按名猜测，违反"判定引用目标必须落到目标文件里有没有这个函数" |

复核命令（只读）：
```powershell
Select-String -LiteralPath '<CENTER>\01_Server\Production\GameServer64_ch1\data\script\dungeon2\794013_Final.mint' -Pattern 'server\s+void\s+(OnNpcDie|OnKillMonster2?)\b'
```

## 三、勘误前后哈希对照

| 文件 | 勘误前 SHA256（原报告哈希，保留） | 大小 | 勘误后 SHA256 | 大小 | 追加块 |
|---|---|---|---|---|---|
| `GAPS.md` | `BED221B6FF6E2C317EF48B5CCA9520AF9017E0A1C151FF976C14311B56A1AAE3` | 6,057 B | `1E65C9C427DDF602DD091543B41918464D35488BFBD9FD441AFE2598F08A0530` | 7,348 B | L60–L67（8 行） |
| `ISSUES.md` | `741093C97AFCABD713A28415B7E6D95B594D132FABD0E9945FEAE94B08CEBA4F` | 3,660 B | `AAC857D849006CCF04181BADBB09543E30F8F10E2A29915C9715A402AF87E893` | 4,763 B | L22–L32（11 行） |
| `REPORT_384.md` | `17C68EF7EA28D0D5BAB97A273A7261831CD1AADB4D5668B8403995F1577B5E19` | 13,680 B | **未改动，哈希不变** | 13,680 B | — |

## 四、"原文零改动"的机器证明（关键）

方法：把勘误块按行精确切除（GAPS 8 行、ISSUES 11 行），其余行按原文件行尾（LF，无 BOM、UTF-8）重新拼接后计算 SHA256：

| 文件 | 切除勘误块后重算 | 是否等于原报告哈希 | 结论 |
|---|---|---|---|
| `GAPS.md` | `BED221B6FF6E2C317EF48B5CCA9520AF9017E0A1C151FF976C14311B56A1AAE3` | **是** | 除追加块外正文 0 字节变化 |
| `ISSUES.md` | `741093C97AFCABD713A28415B7E6D95B594D132FABD0E9945FEAE94B08CEBA4F` | **是** | 除追加块外正文 0 字节变化 |

原始证据输出：`<CENTER>\07_Deploy\G22-385\EVIDENCE\07-errata-384.txt`

## 五、连带说明（不篡改历史）

1. `<CENTER>\07_Deploy\G22-384\SHA256SUMS.txt` 里的 `GAPS.md` / `ISSUES.md` 哈希仍对应**勘误前版本**，属正常历史记录，**不重算、不改写**；勘误后哈希以本文件为准。
2. 已入库的历史证据（`docs/G22-384/` 下同名文件）保留勘误前版本；仓库中新增本文件与勘误后副本，二者并存可对照。
3. `GAPS.md §E` 的 `puzzle_20201013_season.mint` 行、§F 单点列表（含 `794013`（见 E）指向）**未改动**，§F 的"见 E"仍指向 §E 里已勘误的段落。
4. 384 的分级数字（P0=0 / P1=0 / P2=8 / P3=6 / UNKNOWN=7）**不变**：P2-6 仍是真实缺陷，只是"应指向哪个文件"更正。

## 六、后续

- 修正实现：G22-385 / 385R 候选包（ch1 + house，4 文件 10 处），见 `07_Deploy\G22-385\REPORT_385.md`。
- **生产部署仍未授权**，本勘误不触发任何部署动作。
