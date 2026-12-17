# MOD-33 调用表

`Mod33DodgeRules` 全是静态纯函数；键用 `Mod33DodgeKeys.resolve(cfg, dev)`（`res`）。闪避公式全由 `P07AndreusCombosDodge`（hide_pct、fresh、chance、foe）给，这里只决定躲藏常驻与轻步份数是否计入。

| 调用 | 何时 | 结果 | 写什么 |
|---|---|---|---|
| `start(res, o)` | 开战前算闪避（`o`：hide_card、free、disabled、weight、capacity、light） | 躲藏键关或无 01P3 → 常驻 0；轻步键关 → 额外层 0（固有一层留着）；分列 hide / base_layers / extra_layers / pct，另给持牌原样 | 不写 |
| `trial_input(s)` | T24 样本 | 持 01P3、四份轻步、实时空格与实重 | 不写 |
| `ticket(res, s)` | 打开确认 | 按实例的携带（uid、名、委托货、实重、格）、空格、实重、换轻、两键、概率 | 不写 |
| `confirm(res, s, ticket)` | 点确认 | 已锁 `mod33:locked`；任一项变了 `mod33:stale`（同名 A、B 换位也算）；否则锁快照与开战状态 | 写快照 `locked` 与 `fight` |
| `met(s)` | 判目标 | A 这一件在且概率 ≥ 45 | 不写 |
| `hit(s, id, roll, loss)` | 送一次可闪出手 | `P07AndreusCombosDodge.foe` 原结果加 `next`（下一击概率）与 `hide`；同一事件重发回原结果 | 更新 `fight` |

供选（候选里有没有躲藏、轻步）归 MOD-31，本卡不碰。锁定后改键不回写这一场；下一场重新读键。
