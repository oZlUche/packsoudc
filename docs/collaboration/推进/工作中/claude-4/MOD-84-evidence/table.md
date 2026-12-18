# MOD-84 证据表（tools/mod_84_exchange.gd 输出）

```
# MOD-84 返程整批换料和单件拆分（L2-08 演练 LOOP 图，MOD-69 之上）

## 开关

| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|---|
| return.swap | MOD-84 | 07S1 | true | ["MOD-19", "MOD-69"] | mod84 (switches + receipts; the practice keeps the batch) | true |
| return.split | MOD-84 | 07S3 | true | ["MOD-19", "MOD-69"] | mod84 (switches + receipts; the practice keeps the batch) | true |

## 调用点

- a batch waits before it lands: what can be swapped / split → `Mod84Exchange.quote(state, cfg)`
- the player picks swap / split / keep → `Mod84Exchange.swap / split / keep(state, cfg, book, ticket)`
- a walking step / a walk / 07S2 one more try (a hit may wait for a choice) → `Mod84Exchange.step / walk_to / walk_on / again(state, cfg, ...) (MOD-69 inside)`
- a forced encounter is over (a held batch may wait for a choice) → `Mod84Exchange.end_encounter(state, cfg)`
- save / load → `Mod84Run.save / restore`
- 宿主需要：a choice gate: _can_choose, swap_offer and split_offers ask Mod84Exchange.eff(p, cfg) per card; until then Mod84Exchange takes the card that is off out of picks for the one call and puts it back at the same index（P07ScavengerReturnPractice._can_choose / swap_batch / split_item check holds(07S1 / 07S3) directly (core/run/faith/p07_scavenger_return_practice.gd)）

## 同种子 4：4 → 0 → 4 命中（持 07S1 + 07S3）

| 开关 | 等选 | 换报价 | 拆报价 | 换 | 拆 | 留 | 地面 |
|---|---|---|---|---|---|---|---|
| 都开 | 是 | mist_crystal | 1 件 | 成（mist_crystal） | 成（bitter_endive、meat_scrap） | 成（golden_wheat） | 见各列 |
| 关换 | 是 | disabled | 1 件 | disabled | 成（bitter_endive、meat_scrap） | 成（golden_wheat） | 见各列 |
| 关拆 | 是 | mist_crystal | disabled | 成（mist_crystal） | disabled | 成（golden_wheat） | 见各列 |
| 都关 | 否（直接落地） | — | — | — | — | — | golden_wheat |
| 换坏值 | 是 | invalid | 1 件 | invalid | 成（bitter_endive、meat_scrap） | 成（golden_wheat） | 见各列 |
| 未持（原演练） | — | — | — | — | — | — | golden_wheat |

## 其它情形

- 报价后两项都关：换 disabled、拆 disabled、留 成（落地 1，地面 golden_wheat）
- 战中暂存：命中后批状态 held、报价 held、地面 0；遭遇结束后报价 成（换 mist_crystal）
- 连点：先换 成（新 UID 1930000001），再拆 settled、再换 settled；地面 1 件
- 存档失败重试：首交 UID 1930000001；同号重发 replay=true UID 1930000001；回到存前重交 UID 1930000001、演练一字不差 是
- 回执核对：版本不对 stale；UID 集不对 stale；换的目标不对 target
- 绿换两白：1930000000 号 golden_wheat（卖价 7）→ bitter_endive、meat_scrap（合计 4）
```
