# MOD-38 调用表

`Mod38RatRules` 全是静态纯函数；键用 `Mod38RatKeys.resolve(cfg, dev)`（`res`，键名 `dodge.rat`）。计数、冷却、补层规则全由 `P07AndreusCombosDodge` 的 fresh、mine、foe、chance 给。

| 调用 | 何时 | 结果 | 写什么 |
|---|---|---|---|
| `start(res, o)` | 开战（`o` 照原服务 fresh 的选项，`rat` 为持有份数） | 键开 = 原份数；键关 = 0（不计数、不开冷却、不补层）；持牌原样列在 `cards` | 战斗副本 |
| `send(s, ev)` | 每个事件（`side` = me / foe） | 原服务回执加 `trigger`（本场第几次补层，0 = 没补）、`next`（下一击概率）、`count`、`cool`；同一事件重发回原回执 | 更新副本 |
| `retune(s, res, held)` | 同场改配置 | 从下一事件起按新键计，计数清零（不补算旧攻击），层数与冷却不动 | 返回新副本 |
| `run(res, o, events)` | 整段复算 | 逐事件回执与合计（触发次数、实损、末层） | 不写 |

供选归 MOD-31；本卡不需要 MOD-33、34 的代码。实局战斗接入归一线。
