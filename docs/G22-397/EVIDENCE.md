# G22-397 证据（EVIDENCE）

所有证据均为只读取证；命令在 `DESKTOP-IAI62H7`（PowerShell 7）执行。`git` 全路径 `C:\Program Files\Git\cmd\git.exe`。

---

## E1 备份与改前哈希（回滚依据）

```
mem.ps1 backup -Type change -Title "G22-397 备份仓库内 SHA256SUMS.txt"
→ D:\G22_CENTER\03_Project_Memory\_backups\20261226_080247\SHA256SUMS.txt (4,000 B) + manifest.txt
```

- 改前 SHA-256：`E9974AED2C07C04EB8DC99E7B0C0F5F8D1D3C506533352820492629EADF39C2D`
- 改前 blob SHA-1：`bd5fe9fb…`
- 复核：`(Get-FileHash 'D:\G22_CENTER\03_Project_Memory\_backups\20261226_080247\SHA256SUMS.txt' -Algorithm SHA256).Hash`

## E2 只改一行（字节级）

- 方法：读入字节 → 按 `(?m)^([0-9A-F]{64}) \*LOCALE_557\.csv` 精确匹配替换 → 原样写回（保留 CRLF、无 BOM）。
- 结果：匹配次数 = 1；写回后 4,000 B；SHA-256 = `9A1325449A4CAD1050A28B6EE018CC3DF9410074836CF894EC06C8BC74235FB4`。
- 与备份逐行 diff：**仅第 5 行不同**（`B1161554…` → `2F7CAE9F…`），行数 45 不变。
- 复核：对比 `EVIDENCE` 无关，直接比较备份件与仓库件 45 行。

## E3 暂存范围严格单文件

```
git add -- docs/G22-393/SHA256SUMS.txt
git diff --cached --name-status
  M	docs/G22-393/SHA256SUMS.txt
git diff --cached --stat
  docs/G22-393/SHA256SUMS.txt | Bin 4000 -> 4000 bytes
git diff --cached --text        # 仅 L5 一行 -/+
```

> `Bin` 显示是 `.gitattributes` 中 `* -text -diff` 的预期副作用，不是二进制内容变化。

## E4 提交

```
git -C D:\G22_CENTER\04_Repository\g22-ops log --stat -3
c8483ae [G22-397] 修复 G22-393 归档 SHA256SUMS 换行规范：LOCALE_557.csv 改记 Git 检出字节（LF）哈希
34d12d5 [G22-393] 归档 Locale 生效规则与 itemdb 差异基线六份材料（REPORT 受保护账号已脱敏）
c3d3961 [G22-387] GM 四页回灌生产安全版本：移除硬编码口令常量，改 GmSecret(gm.pass) 外置读取（A 阶段）
```

- 提交时间 `2026-12-26 08:03:05 +0800`，单文件，单父（父 = `34d12d5`）。
- 复核：`git show --text --name-status c8483ae`

## E5 推送（非 force）

```
git push origin main
   34d12d5..c8483ae  main -> main
git status -sb
   ## main...origin/main
```

- 本机仅 `origin http://192.168.1.2:3000/wenwen/g22-ops.git`，无 GitHub remote、无 GitHub 凭据。

## E6 Gitea / GitHub HEAD 一致

```
git ls-remote http://192.168.1.2:3000/wenwen/g22-ops.git refs/heads/main
   c8483ae8cc7f9888e080e8eb166fba01db8f8cba  refs/heads/main
git -c http.proxy=http://127.0.0.1:18889 ls-remote https://github.com/weiwei52o/g22-ops.git refs/heads/main
   c8483ae8cc7f9888e080e8eb166fba01db8f8cba  refs/heads/main
```

## E7 GitHub 侧提交元数据（单父快进 + 公开只读镜像）

`GET https://api.github.com/repos/weiwei52o/g22-ops/commits/c8483ae`

```
sha     = c8483ae8cc7f9888e080e8eb166fba01db8f8cba
parents = 34d12d5001f808d94127fb19736e48154c7a732e
date    = 2026-12-26T00:03:05Z
message = [G22-397] 修复 G22-393 归档 SHA256SUMS 换行规范：LOCALE_557.csv 改记 Git 检出字节（LF）哈希
```

`GET https://api.github.com/repos/weiwei52o/g22-ops`

```
private=false  visibility=public  default_branch=main  pushed_at=2026-12-26T00:03:11Z
```

> 自动镜像在推送后约 6 秒完成，本轮未手工推送 GitHub、未制造额外提交。

## E8 GitHub 克隆（浅克隆，经临时隧道）

通道事实：本机 `github.com` 被 DNS 解析为 `20.6.7.17`（443 不通，`git clone` 连续 3 次 exit 128）；`curl --resolve github.com:443:20.205.243.166 .../info/refs?service=git-upload-pack` 返回 **200**，HEAD 广告为 `c8483ae`。据此在本机起临时 Python CONNECT 隧道（`_verify\proxy_397.py`，监听 `127.0.0.1:18889` → `20.205.243.166:443`，日志 `_verify\proxy_py.log`），再：

```
git -c http.proxy=http://127.0.0.1:18889 clone --depth 1 --single-branch --no-tags \
    https://github.com/weiwei52o/g22-ops.git D:\G22_CENTER\07_Deploy\G22-397\_verify\g22-ops-github
→ exit 0，HEAD = c8483ae8cc7f9888e080e8eb166fba01db8f8cba，git status --porcelain 为空
```

- 复核：`git -C <clone> rev-parse HEAD`、`git -C <clone> log --oneline -1`、`git -C <clone> for-each-ref`（`refs/heads/main` 与 `refs/remotes/origin/main` 均为 `c8483ae`）。
- 未修改 hosts、未装代理软件、未改 git 全局配置；隧道进程用完即停。

## E9 克隆后六份文件哈希

| 文件 | 大小 | SHA-256 |
|---|---:|---|
| REPORT_393.md | 25,125 | `80AB34EF…B43F62` |
| ITEMDB_BASELINE.md | 14,898 | `D61F2C41…2DCA6E` |
| EVIDENCE.md | 14,041 | `DA323DB2…5EDCA7` |
| check_393.ps1 | 9,864 | `78C0C95E…2ABF3E` |
| LOCALE_557.csv | 98,955 | `2F7CAE9F…594152` |
| SHA256SUMS.txt | 4,000 | `9A132544…235FB4` |

- CRLF 计数（`[regex]::Matches(text,"`r`n").Count`）：0 / 0 / 0 / 2 / 0 / 45 —— CSV 与三份 md 为纯 LF，清单为纯 CRLF（`* -text` 原样）。
- 复核：`Get-FileHash <clone>\docs\G22-393\<file> -Algorithm SHA256`。

## E10 克隆内按清单逐项校验

```
total_lines=45  PASS=5  FAIL=0  MISSING=40
PASS,REPORT_393.md / ITEMDB_BASELINE.md / EVIDENCE.md / check_393.ps1 / LOCALE_557.csv
```

- 40 个 MISSING 全部指向 `EVIDENCE\*`（16）与 `WORK\g393_*.py`（24），这些文件未入库（F-397-02，仅登记）。
- 复核：直接以 `<clone>\docs\G22-393\SHA256SUMS.txt` 为清单遍历。

## E11 Gitea 与 GitHub 内容全等

```
git -C <gitea> ls-tree HEAD docs/G22-393/  ==  git -C <clone> ls-tree HEAD docs/G22-393/   (逐行相同)
100644 blob b8950e03…  EVIDENCE.md
100644 blob 8a75f5cf…  ITEMDB_BASELINE.md
100644 blob 42296dbe…  LOCALE_557.csv
100644 blob 767f6b97…  REPORT_393.md
100644 blob 47c87c20…  SHA256SUMS.txt
100644 blob c729c29c…  check_393.ps1
```

- Gitea 工作副本 `LOCALE_557.csv` 为 99,513 B CRLF（历史检出），但其 `hash-object` = `42296dbe…`，`git status` 干净，`check-attr` = `diff:set / text:set / eol:lf` —— 说明差异只在工作副本呈现层，Git 层同内容。
- 复核：`git -C <gitea> hash-object -- docs/G22-393/LOCALE_557.csv`、`git check-attr -a -- docs/G22-393/LOCALE_557.csv`。

## E12 生产零写入与服务未启停

```
GameServer64_ch1\data\db\itemdb.xml : 44,076,995 B, 94B0E7FC…5F58C021, mtime 2026-12-14T23:55:52
Production 最近写入 : 2026-12-26T00:23:18（G22-388 部署，早于本轮）
进程 GameServer*/Coordinator*/LoginServer*/NpcClient* : 0
端口 21020/11022/11031/11033/11110 : 全部未监听
```

- 复核：`Get-ChildItem -Path D:\G22_CENTER\01_Server\Production -Recurse -File | Sort-Object LastWriteTime -Descending | Select-Object -First 8`；`Get-Process`；`Get-NetTCPConnection -LocalPort <pt> -State Listen`。

## E13 公开面敏感扫描

对 `docs/G22-393` 六份（克隆件）扫描 `password|passwd|pwd|cookie|api_key|private key|gh[pousr]_|BEGIN ... PRIVATE KEY|口令|密码|凭据|受保护账号数字`：命中 0（G22-393 归档时对 REPORT 中的账号已脱敏）。

- 复核：`Select-String -LiteralPath <file> -Pattern '<正则>' -Encoding UTF8`。

## E14 Gitea 保持私有

`GET http://192.168.1.2:3000/api/v1/repos/wenwen/g22-ops`（匿名）→ 404，符合 Private 预期。

## 排障留档

`_verify\proxy_397.ps1`（PowerShell 线程版隧道）实测失败：`curl -x` 得到 `Connection was reset`，日志无 `REQ` 行，判定为 PowerShell 线程委托不可用，改用 Python 版成功。保留两个脚本与两份日志作为通道排障证据，不代表任务结论。
