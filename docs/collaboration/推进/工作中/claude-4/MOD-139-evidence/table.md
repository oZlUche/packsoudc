# MOD-139 主动技能发动 / 代扣与开战标记（free_mode；本层预览 → 请求 vs 原入口直接调）

## 调用点

- activate：GameFlow.use_skill / RunState.use_skill (map button, prebattle key for show_prebattle skills): Mod139Run.charge(rid, look(id, activate).ticket)
- consume：HunterSystem.flee (ctx.flee_skill -> RunSkills.consume): Mod139Run.charge(rid, look(id, consume).ticket); the escape itself stays in flee
- fighting：battle screen open/close: set_fighting(true/false); new charges are refused while set
- marks：buff bar / save: marks() lists paid battle flags by request id and whether prepare_battle already redeemed them
- save：run save: to_dict under key mod139 next to skills; load via Mod139Run.attach(run, saved)

## 请求与原入口

| 情形 | 预览 | 本层结果 | 本层后的账 | 原入口后的账 | 一致 |
|---|---|---|---|---|---|
| 替身发动 | 能用 | 成（替身被发动 1 次） | 次数 1 / 冷却 2 / 立旗 否 | 次数 1 / 冷却 2 / 立旗 否 | 是 |
| 替身代扣 | 能用 | 成（替身被发动 0 次） | 次数 1 / 冷却 2 / 立旗 否 | 次数 1 / 冷却 2 / 立旗 否 | 是 |
| 替身发动失败 | 能用 | activate_failed（替身被发动 1 次） | 次数 2 / 冷却 0 / 立旗 否 | 次数 2 / 冷却 0 / 立旗 否 | 是 |
| 突击发动（立旗） | 能用 | 成（躲避 0 步） | 次数 2 / 冷却 0 / 立旗 是 | 次数 2 / 冷却 0 / 立旗 是 | 是 |
| 躲避代扣 | 能用 | 成（躲避 0 步） | 次数 1 / 冷却 0 / 立旗 否 | 次数 1 / 冷却 0 / 立旗 否 | 是 |

## 其余情形

| 情形 | 结果 |
|---|---|
| 同号请求两次 | 第二次 回放；替身被发动 1 次；次数 1 / 冷却 2 / 立旗 否 |
| 走一步后拿旧凭据 | stale；次数 1 / 冷却 1 / 立旗 否 |
| 立旗后关主动，连打两场 | 新请求 off；对方生命上限 1207500 → 845250、1207500（原 1207500）；标记 已兑现 |
| 战斗屏开着 | in_battle |
| 定稿样例偷袭：发动后到休息点 | 次数 3 → 2 → 3；求饶 passive |
