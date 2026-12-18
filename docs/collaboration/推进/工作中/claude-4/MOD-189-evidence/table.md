# MOD-189 精英与首领额外掉落的去向（原入口 NodeEvents._settle_won / bounty_drop / _gets_elite_chest / _leave_elite_chest）

## 调用点

- settle：NodeEvents._settle_won call sites (node battle win, search ambush win, hunter win, smite): Mod189Run.settle(node, type, content, ctx) (bounty eligibility / own stream / single route; replay per fight)
- config：run start and load: Mod189Run.cfg = Mod189Config.from(switches) (loot.bounty, default on, bad value = off for this item only)
- capture：battle won event, first time only: id = Mod189Run.capture(node, type); keep the id with the event and pass it to settle on every re-report
- save：run save: to_dict under key mod189 (receipts per captured fight id slot@run@node@type#seq; seq kept)

## 同种子两局对照（左 = 开着本层，右 = loot.bounty 关）

| 场景 | 额外一件 | 去向 | 宝箱里 | 尸体多出 | 尸体少了 | 保底同 | 金币同 | 核对 |
|---|---|---|---|---|---|---|---|---|
| 精英留箱 | glazed_inkstone | chest | glazed_inkstone | — | — | 是 | 是 | 通过 |
| 精英已有箱 | glazed_inkstone | loot | — | glazed_inkstone | — | 是 | 是 | 通过 |
| 精英不留箱 | glazed_inkstone | loot | — | glazed_inkstone | — | 是 | 是 | 通过 |
| 地图关精英箱 | glazed_inkstone | loot | — | glazed_inkstone | — | 是 | 是 | 通过 |
| 首领 | gilded_bust | loot | — | gilded_bust | — | 是 | 是 | 通过 |
| 普通敌人 | —（not_bounty_type） | none | — | — | — | 是 | 是 | 通过 |
