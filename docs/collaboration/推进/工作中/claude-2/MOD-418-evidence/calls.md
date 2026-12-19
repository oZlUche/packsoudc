# MOD-418 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 抽缩放 | `ContentImporter._pull_reaction_scaling` | 遍历 `effects[i]` 里值为表的键（`buff` 除外）：`per_stack`（数）/ `stacks: "n"` / `stacks: "n/2"` / `seconds: "n"`（须 max）认作缩放，记一行 `{effect, field, kind, x, max}`；效果里换成占位 1 或 1.0（时长删掉）；别的写法留给 `_fill` 报错 |
| 查落点 | `ContentImporter._check_reaction_scaling` | 字段得是效果上真有的数字；时长只给不可叠、会过期的 apply_status |
| 算值 | `ReactionDef.value_of` / `effects_for(n)` | per_stack = N × X，n / seconds = N，n/2 = N 整除 2；`max > 0` 才封顶；值为 0 整条效果不跑；整数字段 `roundi` |
| 写回 | `ContentExporter._reaction_out` | 删掉 scaling 键，按行把内联写法写回 `effects[i][字段]`，max 一律写成浮点 |
| 调用 | `ReactionResolver` 结算时 `def.effects_for(n)` | 本卡不注册、不结算，只在内存里比字段值 |
| 不碰 | `ReactionDef.describe_effects`（百科 / 悬浮窗） | 卡里要求不触碰 |
