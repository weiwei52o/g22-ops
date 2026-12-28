# G22-452R-2｜ROLLBACK（本轮回滚手册）

本任务只改 3 份 Markdown 文档 + 2 份清单 + 日志，**不碰生产、不碰 ACL、不碰服务、不碰云盘**，因此回滚面很小。下面是"万一要退"的唯一正当路径。

## 1. 本轮回滚不适用（默认情形）

- 默认**不回滚**：改动是定点替换，且改前字节完整保存在 `D:\G22_CENTER\07_Deploy\G22-452R-2\work\before\`，随时可逐字节比对。
- 若复核认为某处措辞需要调整：**在同一方向上再做一次正向修正并新建 tag（`-r3`）**，不要"退回去"，避免在口径上来回摆动。

## 2. 必须回滚时的唯一正当做法（Git 侧）

- 唯一手段是 **`git revert <sha>`**：产生一个"反向提交"，靠新提交表达回退，**不改写任何既有提交**。
- 回退点用 **新建版本 tag** 表达（`-r3`、`-r4` …），既有 tag 一律不动。

```
# 1) 定位本次补正提交
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops log --oneline -3

# 2) 用普通 revert 产生"反向提交"（不改写历史、不改既有提交）
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops revert --no-edit <本次补正提交sha>

# 3) 正常推送（无 force）
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops push origin main
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 push github main

# 4) 回退点用"新建版本 tag"表达，不动既有 tag
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops tag g22-452-final-r3 HEAD
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops push origin refs/tags/g22-452-final-r3
"C:\Program Files\Git\cmd\git.exe" -C D:\G22_CENTER\04_Repository\g22-ops -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 push github refs/tags/g22-452-final-r3
```

## 3. 明确禁止

- **禁止** `git reset --hard`（会丢提交、破坏审计链）；
- **禁止** `git tag -f`（会移动既有 tag，`g22-452-final` 与 `g22-452-final-r1` 必须保持原值）；
- **禁止** `git push --force` / `--force-with-lease`（对 `main` 与任何 tag 一律禁止）；
- **禁止** `git commit --amend`、`git rebase`（会改写既有提交）；
- **禁止** 用"删除 tag 再重推同名 tag"的方式伪装回滚。

## 4. 意外写入的处置（若回滚过程本身出错）

1. **立即停止**当前操作，不重试、不连点、不"再修一下"。
2. **保留现场**：记录时间、路径、执行的命令、当时的 `HEAD` 与目标 tag 的 `rev-parse` 值。
3. 对受影响文件**取哈希**并与 `work\before\` / 仓库 blob 比对，判定是"仅工作区脏"还是"已入库"。
4. 上报幽幽，由复核决定恢复路径；**不得**自行 `reset --hard` 或 force 推送"修好它"。
5. 若涉及生产目录（本任务不应发生）：按 G22-451/452 的 ACL 取证流程先取 SDDL 再比对，不改 ACL、不启停服务。

## 5. 回滚后必须复核

- `git rev-parse HEAD` 与 `origin/main`、`github/main` 一致；
- 既有 tag `g22-452-final=ed2b067…`、`g22-452-final-r1=99264b7…` **未被移动**；
- 新 tag（`-r3` 等）指向回退后的提交；
- 生产目录 `Production` 顶层仍 71 项、根仍继承态、RAR 三卷与 5 项保护哈希未变；
- 云盘客户端 0 进程、同步库哈希未变（本轮全程未启动云盘）。
