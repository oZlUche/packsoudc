# MOD-149 调用

- `Mod149BattleCoins extends NodeEvents`，`new(graph, cfg := {})`；`cfg["battle.coins"]` 默认开。其余字段（钱包、经济规则、难度、掉落规则、hooks）同原 NodeEvents，由开局方填。
- `breakdown(node, content) -> {strength, depth, difficulty, base, mult, amount, economy}`：只读，`base` = 原 `EconomyRules.battle_reward(强度, 深度, 难度)`，`amount` = `roundf(base × RunContext.battle_reward_mult)`（同原取整）；不碰钱包、不动随机数、不记账（模拟战果单列）。
- 场次：接原 `battle_finished(node, result, won)`，每个点按第几场记一行 `ledger["点:第几场"] = {node, seq, won, expected, paid, booked, why}`；输了直接记 `mod149:lost`、不欠钱。
- 覆写 `_pay_battle_reward(node, content)`（原 `_settle_won` 在掉落、尸体、精英箱之后调它）：这一场已记过 → `dups` +1、不付（`mod149:dup` 不覆盖原因）；停金币 → 记 `mod149:off`、不付；缺钱包 / 经济规则 → 记 `mod149:no_wallet`；否则调原服务一次，`paid` = 钱包差额，和应付对不上记 `mod149:diff`。
- 不是打赢后来的调用（没有对应场次）不付。事件、尸体、精英箱、其他进账都不当作已付凭证；不重跑整场。
- `rows_at(node_id)`、`paid_total()`；`coins_to_dict / coins_from_dict`：开关、账、各点场数、重复次数、当前场次（存读后整数归一），恢复后重复通知不再付。
