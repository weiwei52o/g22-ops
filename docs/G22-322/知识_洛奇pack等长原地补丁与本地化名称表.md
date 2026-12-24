# 洛奇 pack 等长原地补丁 + 本地化名称表（可用技能）

- 建立：2026-12-24（G22-322）
- 证据等级：名称表/段哈希/逐字节 diff = E2（离线执行并通过）；实机呈现 = 待 E4
- 适用：G22 客户端 `02_Client\Client\package\*.pack` 内任意 `isc=1`（zlib）条目需要改内容、且**不允许改变整包体积**时

## 一、为什么必须"等长原地"

客户端改包若在包尾追加或改变条目压缩长度，`files.txt` 里 `package/470_SQ.pack|433536262|<sha256>|C` 这一行的整包 SHA 就变；启动器按整包校验 → **全量重下 433MB**。用户硬约束：改包必须等长原地，禁止包尾追加（`p1_AQ0xAA1f_U8`）。

另外：客户端读取是 **pack 优先、data 兜底**（`p1_AQ4mvDMqIoU`），所以改 `data\local\xml\xxx.txt` 松散副本**不会生效**，必须改 pack 里的条目（松散副本同步改只是为了 `files.txt` 另一条目的校验一致）。

## 二、定位步骤（实测可用）

```python
import sys; sys.path.insert(0, r"D:\G22_CENTER\05_Tools\Utilities\RE_Tools\_scripts")
from pack_index import Pack, decrypt
p = Pack(r"D:\G22_CENTER\02_Client\Client\package\470_SQ.pack")
# 条目元组顺序（易错！）: (name, flag, seed, off, cs, us, isc)
e = [x for x in p.entries() if x[0] == r"local\xml\npcinfo.china.txt"][0]
ABS = p.data_start + e[3]        # 文件内绝对偏移 = data_start + 相对 off
```

- `Pack.data_start = 1000320`（本包实测），`decrypt(data, seed)` 为纯异或（MT keystream），加解密同一函数。
- **坑**：直接 `f.seek(e[3])` 会漏加 `data_start`，precheck 报段哈希不符。
- **坑**：`e[6]` 是 isc（是否压缩），`e[2]` 才是 seed；拿 `e[6]` 当 seed 会报 `incorrect header check`。
- `isc=0` 的条目（`color/*.raw`、`world/*.area` 等）不是 zlib，别拿去抽样解压，会产生大量假噪音。

## 三、等长压缩求解（核心技巧）

原条目解压长度固定（本例 71,648 B），压缩后长度也必须严格等于原来那个数（本例 21,033 B）。**标准 zlib 任意 (level, memLevel, strategy) 组合都命中不了**（level9=21017、level8=21035、level7=21037，全参数空间为空）。

可用解法：**分段 `Z_SYNC_FLUSH` 调长**。

```python
import zlib
def squeeze(data, target, level=8, mem_level=9, wbits=15, strategy=0, flush_at=None):
    co = zlib.compressobj(level, zlib.DEFLATED, wbits, mem_level, strategy)
    out = b""
    prev = 0
    for pos in flush_at:
        out += co.compress(data[prev:pos]) + co.flush(zlib.Z_SYNC_FLUSH)
        prev = pos
    out += co.compress(data[prev:]) + co.flush(zlib.Z_FINISH)
    return out
```

- 本例：`level=8, memLevel=9, wbits=15, strategy=0, flush_at=[18598, 45838]` → 输出**正好 21,033 B**，且自解压等于目标字节。
- 同族可行方案（key 216 用 level9+3 次 flush；450/451/452/453/471/472 等）已脚本验证，可作备选。
- 落盘方式：**自写字节区间覆盖**（`f.seek(ABS); f.write(new_blob)`），不要用 `pack_tool.py put`——它对 `isc=1` 要求重压长度严格等于原 cs，给不出等长就会拒绝或改长。

## 四、同步要改的发布链（漏一个就出问题）

| 落点 | 改什么 |
|---|---|
| `_master\updates\package\<pack>` | 下载源整包（字节区间覆盖，体积不变） |
| `02_Client\Client\package\<pack>` | 本机镜像整包（同上） |
| `_master\updates\package\<pack>.chunks` | 1MB 块 md5 清单（`off size md5\n`），只重算被改块（本例仅第 97 块） |
| `data\local\xml\<表>.txt` | 松散副本同步（另一条目校验用） |
| `_master\Launcher\files.txt` + `wwwroot\web\Launcher\files.txt` | **等长 hex 替换**：`470_SQ.pack` 行的整包 sha256（64 hex→64 hex，行长度不变）；表条目的 md5 |
| `files.txt.sig` ×2 | 重签（canonical = `"G20S2-MANIFEST\n" + version + "\n" + sha256hex(files.txt)`，RSA PKCS#1 v1.5/SHA-256） |
| `verify_cache.txt`（客户端） | `path|size|ticks|hash` 同两条目同步 |
| `version.txt` ×2 | 抬版本号（1.5.97 → 1.5.98），否则玩家端不按新指纹拉块 |

签名私钥实测位置：`D:\G22_CENTER\03_Project_Memory\_archive_g20s2\_secrets\launcher_signing_v1\priv.xml`（1682 B）。**验证办法**：用它重签一次现有 `files.txt`（不写盘），若输出 `launcher-pubkey : True` 且复现现役 `.sig`，说明与 G22 启动器公钥（`04_Repository\g22-ops\tools\launcher_signing\launcher_pubkey.b64`）匹配。

## 五、本地化名称表：NPC 名字显示机制（本轮关键结论）

- 服务端 `db\NpcInfo.xml` 的 `LocalName` **写字面量中文不会被客户端解析**，会回落到该 NPC 的默认名（本轮表现为「娜儿」）。
- 必须写 `_LT[xml.npcinfo.N]`，且键 N 必须在客户端 `local\xml\npcinfo.china.txt`（UTF-16LE+BOM，`键<TAB>值`）里存在。
- 全表 3289 行；本轮要显示的「莱恩」**全表不存在**（只有「依莱恩/帕娜莱恩/禄桢克莱恩驰」），所以必须在客户端表里造键。
- 造键选**同值重复且零引用**的旧键（本例 469，原值「村民」），把值换掉，可保证总字节数不变 → 压缩后长度可等长求解。
- 引用检索必须用**完整键边界** `xml\.npcinfo\.469]`；子串匹配 `npcinfo.469` 会误命中 `npcinfo.469x`（本轮早期因此虚报过引用）。

## 六、称号显示机制

- NPC 头顶的「萌新接待员」不是称号字段，而是**阵营名**：`db\Faction.xml` 的 `<FactionList FactionID="1004" FactionName="jiedaiyuan">` + `<Member NPCName="xinshou" StateLevel*>`，文案来自 `Faction.china.txt` L407 `1004 萌新接待员`。
- 客户端渲染由 `NpcInfo` 的 `DisplayNameType` 控制：全表只有 `all`(3655) 与 `name_only`(303) 两种取值。
- 改 `name_only` 可只显示名字、隐藏阵营名，且**不动阵营成员关系**（不影响接待员阵营逻辑）。备选：把 `StateLevel*` 文案改空，或把 `xinshou` 从 Member 移除（后者影响阵营逻辑，优先级低）。

## 七、自检清单（复用前逐条过）

1. 段哈希改前与基线一致（`client_patch.py precheck` PASS）。
2. 新 blob 长度 == 原 cs，且自解压 == 新内容（离线仿真 `decoded_equals_staged=True`）。
3. 整包体积不变；逐字节 diff 严格落在该条目区间内（本例 102514409–102535440 ⊂ [102514408, +21033)）。
4. 变化的 1MB 块数量与实际一致（本例仅第 97 块）。
5. `files.txt` 行等长（长度前后相同），两份（`_master` 与 `wwwroot`）内容一致。
6. `.sig` 重签后 `self-verify` 与 `launcher-pubkey` 双 True。
7. `version.txt` 是否已抬（不抬则只有本机生效）。
