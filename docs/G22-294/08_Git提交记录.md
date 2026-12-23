# 08｜Git 提交记录（G22-294）

仓库：`D:\G22_CENTER\04_Repository\g22-ops`
远程：`http://192.168.1.2:3000/wenwen/g22-ops.git`（main）
git：`C:\Program Files\Git\cmd\git.exe`（2.56.1）

---

## 一、提交清单

| 序 | commit | 标题 | 内容 |
|---|---|---|---|
| 1 | `a99ff89` | `[G22-294] 新手传送与圣杯发放链溯源：_xinshou 位置被搬走非实体缺失；A-限可逆恢复包(4文件)就绪未部署` | `deploy/G22-294/` 13 文件 + `docs/G22-294/` 8 份文档 |
| 2 | `1fb8abb` | `[G22-294] 补 08_Git提交记录` | `docs/G22-294/08_Git提交记录.md` |
| 3 | 本条（`[G22-294] 08 记录实际提交 hash`） | 把上两条 hash 写回本文件 | 仅改 `docs/G22-294/08_Git提交记录.md` |

基线（上次任务）：`ed19f04` `[G22-293] 08 记录实际提交 hash`

---

## 二、入库内容

### 2.1 `deploy/G22-294/`（13 文件）

| 文件 | 大小 | 说明 |
|---|---|---|
| `g294_stage.ps1` | 5,160 B | 生成器 |
| `apply.ps1` | 3,420 B | 部署器 |
| `verify.ps1` | 2,863 B | 只读判态器 |
| `rollback.ps1` | 2,773 B | 回滚器 |
| `SHA256-改前改后.csv` | 1,223 B | 4 行台账 |
| `backup/GameServer64_ch1/NPC.xml` | 4,305,566 B | 改前原件 |
| `backup/GameServer64_ch1/xinshou.mint` | 149,214 B | 改前原件 |
| `backup/GameServer64_house/NPC.xml` | 4,305,562 B | 改前原件 |
| `backup/GameServer64_house/xinshou.mint` | 149,214 B | 改前原件 |
| `stage/GameServer64_ch1/NPC.xml` | 4,305,564 B | 改后成品 |
| `stage/GameServer64_ch1/xinshou.mint` | 149,479 B | 改后成品 |
| `stage/GameServer64_house/NPC.xml` | 4,305,560 B | 改后成品 |
| `stage/GameServer64_house/xinshou.mint` | 149,479 B | 改后成品 |

### 2.2 `docs/G22-294/`（8 份文档，本次提交）

`README.md`、`01_xinshou现状与历史恢复记录.md`、`02_原版新手传送链.md`、`03_圣杯发放与解锁依赖.md`、`04_方案A与方案B比较.md`、`05_最终推荐修复方案.md`、`06_可逆修复包说明.md`、`07_证据与哈希清单.sha256`，加上本文件共 9 份。

---

## 三、关于入库路径的一个重要决定

包内 `backup/<端>/` 与 `stage/<端>/` 采用**扁平文件名**（如 `backup/GameServer64_ch1/NPC.xml`），而不是照搬生产的 `data/db/NPC.xml`。

原因：仓库 `.gitignore` 含 `data/`、`**/data/` 规则。若包内保留生产目录结构，`NPC.xml` 与 `xinshou.mint` 会因路径含 `data/` 被整体忽略，**部署包将不完整进不了版本库**，clone 后无法部署。

真实目标路径由 `SHA256-改前改后.csv` 的「相对路径」列提供（值为 `data\db\NPC.xml` / `data\script\Zhengzong\xinshou.mint`）。这与既有 `deploy/G22-290`、`G22-291`、`G22-293` 的扁平约定一致。

---

## 四、未入库内容与排除说明

| 项 | 原因 |
|---|---|
| `06_Documentation/G22-294/` 与 `docs/G22-294/` 重复 | 前者是项目记忆侧正本，后者是仓库副本；两者同内容，仓库只收一份 |
| `_selftest/` 沙箱目录 | 临时产物，验证后已删除，不入库 |
| `D:\G22_CENTER\03_Project_Memory` 台账变更 | 记忆目录不在仓库管理范围（§51.3） |
| 正式环境 4 个目标文件 | 本轮零写入，无改动可提交 |

无明文凭据、无 >5MB 单文件、无 `*.pack`/`*.mdf` 等排除项被误提交。

---

## 五、验收

- `HEAD == origin/main`
- `git status` 干净
- 台账 `CHG-20261223-033` 的 Evidence 段已记 `Git: a99ff89`
- `check` / `selfcheck` 双 PASS

---

## 六、生产目录未受影响

本轮**没有**对 `D:\G22_CENTER\01_Server\Production` 做任何 `git` 操作（§51.2 规则 7：生产目录永不 git init / 永不 checkout），也没有把仓库内容落回生产。部署必须走 `apply.ps1` 并等维护窗口授权。
