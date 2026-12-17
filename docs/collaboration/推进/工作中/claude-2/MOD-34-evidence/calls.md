# MOD-34 调用表

`Mod34FeintRules` 全是静态纯函数；键用 `Mod34FeintKeys.resolve(cfg, dev)`（`res`），假退键名沿用 MOD-30 的 `action.feint`（本卡不引入 MOD-30 代码，也不改它的选单）。闪避判定全由 `P07AndreusCombosDodge` 的 fresh、foe 给。

| 调用 | 何时 | 结果 | 写什么 |
|---|---|---|---|
| `options(res, held)` | 战前列方案（`held`：`feint` 持 01S4、`lean` 借势份数） | 普通开战总在；假退要持牌且键开 | 不写 |
| `ticket(res, held, choice)` | 选定方案 | `{choice, feint_on, lean_on, held}` | 不写 |
| `fix(res, held, ticket, base)` | 开战前固定 | 未知 `mod34:choice`；假退键关 `mod34:feint_off`（不改成普通开战、不耗机会）；没牌 `mod34:no_card`；借势键或持牌变了 `mod34:stale`；否则方案 `{feint, lean（键关 = 0）, stamina, stamina_max, …}` | 不写 |
| `fight(plan)` | 开战 | `P07AndreusCombosDodge.fresh(plan)` | 战斗副本 |
| `send(s, ev)` | 每个敌方事件 | 原服务 `foe` 回执加 `draws`（这次取样次数）；同一事件重发回原回执 | 更新副本 |
| `run(plan, events)` | 整段复算 | 逐事件回执与合计（实损、实回、余层、取样次数、终耐） | 不写 |

战斗中不弹选项：方案只在战前副本里固定。实局接入（选单、真实扣机会）归一线 / MOD-30。
