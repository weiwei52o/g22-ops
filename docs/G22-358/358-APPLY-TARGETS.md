# G22-358 apply 目标文件清单与执行顺序

脚本：`07_Deploy\G22-358\apply.ps1`（默认 DryRun；`-Commit` 才写）

## 一、会被改动的文件（正好 4 个物理文件 + 1 个问卷）

| 序 | 角色 | 路径 | 改前 | 改后 | 动作 |
|---|---|---|---|---|---|
| 1 | 发布根松散文本表 | `D:\G22_CENTER\01_Server\Production\_master\updates\data\local\xml\ItemDB.china.txt` | 8,593,205 / `5F398A57…` | 8,593,169 / `E2302BF5…` | 覆盖写（原文件内） |
| 2 | 客户端母本松散文本表 | `D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt` | 同上 | 同上 | 覆盖写（原文件内） |
| 3 | 启动器清单 | `…\Production\_master\Launcher\files.txt` | 177,797 B / `437A7C7F…` | 同长度（该行 size/sha 变化，位数不变） | 单行替换，LF/无 BOM 保留 |
| 4 | 启动器清单签名 | `…\Launcher\files.txt.sig` | 344 B | 344 B（重签） | 重签覆盖 |
| 5 | 版本号 | `…\Launcher\version.txt` | `1.5.98` | `1.5.99` | 覆盖写 |

> `D:\g22\_newshop\server\_master\updates\…` 与第 1 项是**同一物理文件**（Junction，`fsutil hardlink list` 只报 G22_CENTER 一路），因此不单独写第二次；脚本会额外校验别名视角读到的是新字节。

## 二、执行顺序（`-Commit`）

1. **预检（任何写入之前，全部通过才继续）**
   - staged 存在，且 size=`8,593,169`、sha=`E2302BF5…`
   - 两处目标都存在，且 size=`8,593,205`、sha=`5F398A57…`
   - 别名视角 sha 也等于改前哈希
   - `files.txt` 里旧行 `data/local/xml/ItemDB.china.txt|8593205|5f398a57…` 恰好出现 **1** 次，且新行不存在
   - `version.txt` = `1.5.98`
   - 签名脚本、启动器公钥存在，且 `-PrivKey` 已显式传入并存在（脚本不硬编码私钥路径）
   - 任一不符 → 打印 `[FAIL]` + `[STATE] nothing written in this run`，退出 1
2. **备份**（5 个文件 → `03_Project_Memory\_backups\20261225_G22-358\<stamp>`），立即逐文件校验备份哈希与字节数，写 `BACKUP-MANIFEST.<stamp>.csv`
3. **写第 1 项目标** → 立即重读哈希，必须 = 改后哈希，否则停
4. **写第 2 项目标** → 同上
5. **校验别名视角** = 改后哈希
6. **改 `files.txt`**：旧行 → `data/local/xml/ItemDB.china.txt|8593169|e2302bf5…`；断言：内容确有变化、`\n` 数量不变、无 BOM、新行存在、旧行消失
7. **重签 `files.txt.sig`**（`签名更新清单.ps1 -Manifest … -Version 1.5.99 -PrivKey <私钥> -LauncherPubKey <公钥> -Write`），断言 344 B
8. **写 `version.txt`** = `1.5.99`
9. **独立验签**（用启动器公钥验 `G20S2-MANIFEST\n<version>\n<sha256(files.txt)>`）
10. 打印 `=== RESULT: PASS ===` 与回滚命令

> 顺序刻意为"先文本、后清单、最后签名/版本"：中途失败时清单还没指向新文件，客户端不会拿到"清单说新、文件是旧"的组合。

## 三、影响面

- 客户端下一次启动会同步这一条 8.59 MB 松散文件（清单 size/sha 已更新，不会被跳过）
- 版本号 1.5.98 → 1.5.99 会让启动器认为有新版本（这是让客户端拉取的必要条件）
- 服务端进程**不需要重启**：本修复只涉及客户端文本表，服务端 itemdb 与脚本未改

## 四、不在这份清单里的东西

- 任何 `.pack`（含 `470_SQ.pack` / `pack20250523.pack1`）：不写、不重建
- `itemdb.xml`、`youyou.mint`：不动
- 数据库：不碰
- 服务：不启停
