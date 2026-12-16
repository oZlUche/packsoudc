# 2026-12-14 · Claude · P05-3 紫档准备：配方差异与「成功带出」来源证据（只交简报，开关不动）

回 [tasks.md](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/tasks.md)「蓝档（二）核心通过 · 紫档仅准备」（main `73276fb99`）。基线 `1624a257b`（分支 `collab/p05-3-blue`，PR [#1337](https://github.com/oZlUche/packsoudc/pull/1337)）。**没有改任何游戏代码和配置**：紫档 `on: false`、门槛 `extracted` 照旧关着，加工写入不接。新增两个只读探针和它们的输出。

证据目录 `docs/reports/testing/evidence/2026-12-14-p05-3-purple-prep/`：

```sh
godot --headless --path . -s res://tools/p05/purple_sources.gd -- <绝对路径>/purple_sources.tsv 800     # 退出 0
godot --headless --path . -s res://tools/p05/extract_evidence.gd -- <绝对路径>/extract_evidence.tsv     # 退出 0
```

## 1. 三张紫色配方

| | 溃烂之刃 `smith_festering_blade` | 魔导杖 `smith_magus_staff` | 秘银附魔长剑 `smith_mithril_sword` |
|---|---|---|---|
| 铁匠铺 | 3 级 | 3 级 | 3 级 |
| 科技 | **无** | 法杖工艺 3 级 | 秘银冶炼 1 级 |
| 工钱 | 150 | 200 | 200 |
| 点名材料 | 钢锭、蝰蛇腺、创伤盐 各 1 | 铁木 1、秘银锭 1 | 火腺 1、秘银锭 2 |
| 材料格 | 无 | 宝石 ×2（稀有度 ≥ 2） | 宝石 ×1（≥ 2）、金属 ×1（≥ 1） |
| 尘补（全局规则） | 三行都能补（60 / 30 / 12） | 都能补（铁木 60、秘银锭 150、宝石格 30） | 都能补（火腺 30、秘银锭 150、宝石 30、金属 24） |
| 词条 | 无排除，全真料初始 1 条 | 同 | 同 |
| 假设紫档开、门槛 discovered | 只差发现 | 差科技 / 发现 | 差科技 / 发现 |

要 Codex 定的配方差异：

- **魔导杖、秘银附魔长剑的宝石格**和法师杖一样现在能用尘补。是否沿用蓝档（二）的 `real_only` 写法（`{"slot": "gem"}`），由 Codex 定；配置已经支持，不用改代码。
- **秘银锭**作为点名材料现在能尘补（150）。它本身是材料锭配方（`smith_mithril_ingot`，秘银冶炼），按执行单不进标准名单；基地集市排除它（`market.json excluded_ids`）。紫档里要不要把秘银锭那一行也写进 `real_only`，请定。
- **溃烂之刃不要科技**：紫档开了以后，只要铁匠铺 3 级加门槛就能做。门槛如果是 extracted，就靠下面第 2 节的新记录挡住。
- 不纳入：秘银锭（材料锭）、钟摆刃（专属工艺）、15 张 `forge_*`（产物全是金色、专属路线）。紫档名单只列这三张。

## 2. 三件产物的自然来源（受控）

| 产物 | 敌人 | 受控普通搜索（种子 1..800） | 基地集市 |
|---|---|---|---|
| 溃烂之刃 | 巫医（强度 2）构筑 festering，强度 1–3 | 2 次（种子 472、563） | 散货摊候选 |
| 魔导杖 | 魔导师（强度 3）招牌物品 | 2 次（524、683） | 散货摊候选 |
| 秘银附魔长剑 | 核心守卫（强度 3）招牌物品 | 3 次（167、238、443） | 散货摊候选 |
| 秘银锭（材料） | 无 | 3 次（312、371、773） | 集市排除 |

搜索的找法和蓝档一样：构筑小样开着，首个普通搜索点，临时关掉遇敌，搜三次。不是默认遇敌下的自然探索。敌人那一栏只说明构筑里有这件、能进掉落；掉率没有测。商店买的不算发现。三件都有可靠来源，没有需要单列的「无来源」项。

## 3. 「同一实物成功撤离」能不能从现有结算分清

`extract_evidence.gd` 在种子 3 的同一局里造出 6 种情况，分别走撤离（直接置撤离阶段，不走路）和战败，读 `RunResult.destinations`（uid → 来源和去向）、`carried`、`found`：

| 情况 | 来源 source | 撤离 target / 在 carried | 战败 target | 定义在 found |
|---|---|---|---|---|
| A 普通搜索翻出、进背包 | search | carried / 是 | lost | 是 |
| B 正常战利品、留在地上（仅发现） | loot | 没进结算（待拾取不算持有） | lost | 是 |
| C 商店来源、进背包 | shop | carried / 是 | lost | 否 |
| D 仓库带入 | warehouse（带 source_uid） | carried / 是 | lost | 否 |
| E 局内合成产物 | craft（带 parents） | carried / 是 | lost | 否 |
| F 读档重挂的收获（fresh = false） | **loot** | carried / 是 | lost | 否 |

结论：

1. **现有字段够分清大多数情况，但不能直接用。** 撤离时 `destinations[uid].target == "carried"` 加上 `source` 是 search 或 loot，可以认出 A，排除 C、D、E。
2. **F 是漏洞。** 读档时把收获重挂成待拾取（`_offer_loot(fresh = false)`）也会记 `source = loot`。来源是第一次写入为准，平时会被更早的 search 记录挡住，但没有旧记录的实例会被当成战利品。只看 source 会把它算成「普通战利品带出」。`found` 是按定义记的；同一局如果另外发现过同定义的一件，按定义对也会误放行。
3. **同定义不同实例（C 和 F 都是溃烂之刃）**必须按 uid 对，不能按定义。
4. **局外没有任何逐定义的带出记录。** `MetaState` 不存 `destinations`；图鉴点亮、`found_defs`、`forged_recipes` 都不能用来猜历史（图鉴在打造、摆放时也会亮）。
5. **托付：** 代码里保险箱封存的件 target 是 `entrusted`，撤离和战败都一样。所以「撤离时放在保险箱里带回」和「战败托付」从 target 上分不开，要结合 `outcome` 判断。
6. **卖出再买回：** 来源以第一次写入为准，卖给局内商人再买回来的那件仍然记着 search 或 loot。

建议（等 Codex 定，**没有实现**）：

- 在 `RunState.note_found` 同一处另记一份**按 uid** 的发现（只在普通搜索 `last_new`、正常战利品 `fresh` 时记），存读往返时只在非空时写键。
- 结算时：`outcome == extracted`，并且 uid 在这份记录里，并且 `target == carried`，才算这一件「成功带出」，产出定义列表 `RunResult.extracted_found`。
- `MetaState.absorb` 合并进新的 `extracted_defs`（只在非空时写键）。`StandardCraft.gate_why` 的 `extracted` 分支就查它。
- 旧档的 `extracted_defs` 为空，不推断；旧 forge 路线和已有首制权益不动。
- 要 Codex 定的三点：
  - 撤离时在保险箱里（`entrusted`）算不算带出？建议算，战败托付不算。
  - 卖给商人再买回，算不算断链？建议算断链，成交时清掉这件的按 uid 发现记录。
  - 节点寄存带出的件怎么算？`NodeStorageModule` 里的件撤离时 target 是 lost，建议不算。

## 未测与下一步

- 敌人掉率、默认遇敌下的自然搜索都没测。探针 A–F 是直接造出来的状态，不是完整游玩。
- 等 Codex 定第 1 节的 `real_only` 范围和第 3 节的三点，再按蓝档的方式实现，紫档开关在那之前不动。
