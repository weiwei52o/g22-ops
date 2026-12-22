# -*- coding: utf-8 -*-
doc = r'D:\g20s2\docs\G20魔改知识档案.md'
entry = """

## 第 67 条：想真正「不显示」菲尼变身空壳，只能四张宠物表一起删 + data 覆盖（1.3.3）

- 用户反馈 1.3.2 不闪退了，但列表末尾还有那 100 多条；复核确认这 102 条（33000-33101）全是 `AI_Normal = aidescdata_pet_fynnypet`、`Init_Desc = gfPetLeadingJob 피니 펫`，只有 `Skill_Icon_Idx`（31~132）和 `Color1` 不同 —— 是**宠物变身（Fynni）形态表项**，不是可领取的宠物本体，所以本来就不该出现在「生成新的宠物角色」列表里。
- 为什么删必崩：包里 `PetRaceDesc` 663 条，`PetAgeTable` / `PetSkillTable`（12605582B / 包内版）里同样有这 102 条的段落。只删 desc → 另两张表引用了 desc 里不存在的 ID → 客户端登录阶段退出（1.3.0 / 1.3.1 两次实机验证；12-01 的 1.2.24 也是同一个错）。
- 唯一实测过「列表里没有它们、也不闪退」的做法（12-01 的 1.2.26，也是用户记得的那次）：**四张表（PetRaceDesc / PetAgeTable / PetSkillTable / PetGenerationTable）各把这 102 段一起删掉**，走 `data\\db\\pet\\` 覆盖目录（`ijlxx.ini` 的 `UseDataFolder=1`，data 优先于包）+ 写进启动器清单下发，包不动。
- 1.3.3 落地：本机 `data\\db\\pet\\` 里那三张表一直是 12-01 删好的 561 版，只有 `PetRaceDesc.xml` 被 1.3.2 回填成 663 条。把它换回 561 版（`PetRaceDesc.xml.bak_20261203_231744`，930928B / `07ebcbea…`），四表重新一致（age/skill 561 条 ID 全部在 desc 内，缺 0 多 0），清单里只改 `data/db/pet/PetRaceDesc.xml` 一行，版本 1.3.2 → 1.3.3 重签；包 `470_SQ.pack` 保持 `94ea2a35…` 未动，玩家最多下 0.9MB。看板 8/8、静态三方差全过。
- 回滚只需一步：`PetRaceDesc.xml.bak_663_20261203_233821`（1083630B / `a53bc118…`）覆盖回 `data\\db\\pet\\` 与 `updates` 镜像，清单该行改回 1083630|a53bc118，版本回 1.3.2 重签。
- 铁律补充：**宠物列表做「不显示」只能走四表同步 + data 覆盖；改包内单表删条目 100% 崩。**
"""
open(doc, 'ab').write(entry.encode('utf-8'))
print('已追加第 67 条')
