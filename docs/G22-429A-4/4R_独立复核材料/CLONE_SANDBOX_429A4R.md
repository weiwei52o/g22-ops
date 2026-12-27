# G22-429A-4R / 隔离克隆的创建、测试与销毁记录

本文记录 G22-429A-4 轮九例反向验证所用的隔离环境。所有变异都发生在隔离副本内，正式仓库 `D:\G22_CENTER\04_Repository\g22-ops` 与 2R 原始交付目录 `D:\G22_CENTER\07_Deploy\G22-429A-2R` 全程只读。

## 1. 沙箱位置与生命周期

- 沙箱根目录：`D:\G22_CENTER\07_Deploy\G22-429A-4\_sandbox`（与被测包同级的临时目录）。
- 创建：由执行器 `run_p1_negative.ps1` 第 17–18 行显式重建（存在则先删再建）。
- 销毁：两个执行器跑完后删除整个 `_sandbox`；本轮 11:0x 复核 `Test-Path` 为 **False**（沙箱已不存在，见 `EVIDENCE\SANDBOX_ABSENT_429A4R.txt`）。
- 沙箱内所有提交使用临时身份 `-c user.name='g22-probe' -c user.email='probe@local'`，只作用于该条命令，不写入全局/仓库配置。

## 2. P1 五例：隔离克隆

每例独立克隆一次，互不污染：

```powershell
Remove-Item -LiteralPath <sandbox>\<case> -Recurse -Force      # 存在则清
& $git clone --no-hardlinks --local --quiet <正式仓库> <sandbox>\<case>
& $git -C <clone> config core.quotepath false
<变异动作>
& check_429A4.ps1 -Repo <clone> -Sandbox                       # 隔离口径，必带 -Sandbox
```

- `--local` + `--no-hardlinks`：既快（对象本地复制）又不与源仓库共享硬链接，变异不会回写源仓库。
- `-Sandbox`：check 的 C0.1 口径校验要求"非规范仓库必须带 -Sandbox"，同时 C1.11（远端 origin/main == HEAD）在沙箱内按 `SANDBOX-SKIP-ALLOWLIST` 显式跳过并在日志中打印跳过说明——跳过面只有这一项（C1.12 静态校验保证脚本内只有一处跳过注入点）。
- 五例各自的变异与结果见 `P1_REVIEW_429A4R.md` §5；原始日志 `EVIDENCE\logs\P1N1..P1N4.log`、`P1P1.log`，汇总 `EVIDENCE\logs\P1_SUMMARY.csv`。

## 3. P2 四例：审计目录副本

P2 的变异对象是 2R 交付目录而非 Git 历史，因此用目录副本 + `-AuditDir` 指向副本：

```powershell
& $git clone --no-hardlinks --local --quiet <正式仓库> <sandbox>\repo_p2   # 未变异的只读基线仓库
Copy-Item -Path 'D:\G22_CENTER\07_Deploy\G22-429A-2R\*' -Destination <sandbox>\<case> -Force
<变异动作（删件 / 追加 1 字节 / 同名替换）>
& check_429A4.ps1 -Repo <sandbox>\repo_p2 -Sandbox -AuditDir <sandbox>\<case>
```

- 因 2R 目录含子目录，复制必须用 `-Path '<dir>\*'`（`-LiteralPath` 不展开通配）。
- 每次只改一件，其余八件保持原字节，从而保证"只命中目标那一条断言"。
- 四例结果见 `P2_REVIEW_429A4R.md` §5；原始日志 `EVIDENCE\logs\P2D1/P2M1/P2R1/P2OK.log`，汇总 `EVIDENCE\logs\P2_SUMMARY.csv`。
- 跑完后执行器自带 2R 原始目录九件回读打印（应为原值）。

## 4. 正式环境零写入的证明

- 变异性命令（`reset --hard` / `commit-tree` / `reset --soft` / `commit` / `Remove-Item` / 追加写入）全部作用于 `_sandbox\...` 路径；`-C` 参数一律指向沙箱仓库。
- 规范仓库在整轮中只被 `git clone --local` 读取（该命令不写源仓库）。已验证：两轮验证结束后 `git -C <规范仓库> status --porcelain` 为空，HEAD 未变（`89eeb26…`），提交数未变（229）。
- 2R 原始九件与清单哈希复核 0 不符。
- 未启动/停止任何服务，未访问数据库，未触碰账号 1111/123123。
