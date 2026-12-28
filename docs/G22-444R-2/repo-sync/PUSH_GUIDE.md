> **状态更新（2026-12-28）**：GitHub 镜像已同步到 cd1d907695dfe3b9b9d4ebd7e6c872ce4d7d0e7，与 Gitea 一致；本文降级为“应急手工补推方案”。同步存在 5–8 分钟级延迟，本机 TLS 直连 github.com 被重置，但同步链路由其它环节完成（机制本轮 NOT TESTED）。
# G22-444R-2 · GitHub 镜像同步受阻与手工补推指引

## 现状（2026-12-28 实测）
- Gitea（Private，权威）origin/main = `0ea511cafaad9bf90a4b805702029b28b7b716e0`
- GitHub（Public，只读镜像）main = `c9389105fb94d032d39a6c4a0126ff9157a061e1`（未同步，落后 2 个提交）
- Gitea 该仓库未配置 push mirror：API 实测 `mirror=False`、`original_url` 为空、`mirror_updated=0001-01-01`（wenwen/g22-ops 与 wenwen/g22-memory 均如此）

## 受阻原因（三选一均已排除）
1. 本机 Windows → github.com：DNS 正常（20.247.166.64）、TCP 443 可连（True），但 TLS 握手被重置（curl 退出码 52，空响应）；git 报 `Recv failure: Connection was reset`。本机无任何本地代理端口（7890/1080/10808 等均无监听），WinHTTP 为 Direct。
2. 云主机 vm → github.com：`git ls-remote` 可读（匿名），但环境变量 `GITHUB_TOKEN` 为空串（长度 0），`api.github.com/user` 返回 401 Bad credentials；`~/.git-credentials` 不存在。
3. 本机凭据管理器未存 github.com 凭据（`git credential fill` 直接触发交互登录，无已存项）。

结论：当前两侧均无可用写凭证，镜像同步 BLOCKED；不伪造“已同步”。

## 手工补推（任选其一，均不改变提交历史）
### 方式 A：在有 GitHub 凭据的机器上（推荐）
```bash
git clone http://192.168.1.2:3000/wenwen/g22-ops.git g22-ops && cd g22-ops
git fetch <本目录>/g22ops-444r2.bundle main:frombundle   # 若已能从 Gitea 拉到 0ea511c 可跳过
git push origin frombundle:main                          # origin 指向 GitHub
```
### 方式 B：用本目录增量 bundle 直推（bundle 内含 c938910..0ea511c 两个提交，前置提交 c938910 已在 GitHub）
```bash
git init tmp && cd tmp
git remote add gh https://<PAT>@github.com/weiwei52o/g22-ops.git
git fetch gh main:refs/heads/main
git fetch <本目录>/g22ops-444r2.bundle main:refs/heads/frombundle
git push gh frombundle:main --force-with-lease=main:c9389105fb94d032d39a6c4a0126ff9157a061e1
```
### 方式 C：在 Gitea 后台配置 push mirror
仓库 Settings → Repository → Mirror Settings 增加 push mirror 指向 GitHub（需 GitHub PAT 具备 repo 权限），之后由 Gitea 自动同步。

## 校验（同步后应看到）
```bash
git ls-remote --heads https://github.com/weiwei52o/g22-ops.git main
# 期望：0ea511cafaad9bf90a4b805702029b28b7b716e0  refs/heads/main
```

bundle 校验：SHA256 `04e9138407e52cfb3b9abf259302ec1cd9474725a18ca57f259851ac9ce7d231`，大小 84,729 B。