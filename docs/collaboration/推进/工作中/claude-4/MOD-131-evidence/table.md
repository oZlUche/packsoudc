# MOD-131 腰带收取、容量预查与使用（free_mode；本层预演 vs 原入口逐行收）

## 调用点

- probe：ShopSession quote (MOD-119 opts.belt_room <- Mod131Belt.room_probe) / event preview before grant_belt
- grant：RunHooks.belt_grant callers: ShopSession.deal (belt row), GrantBelt.apply, earth perk _grant_belt — whole list through Mod131Belt.grant with the plan ticket
- use：belt bar click -> RunHooks.belt_use; request id from the bar

## 整单预演与实收

| 情形 | 收前 | 单 | 预演（收 / 退：原因） | 原入口逐行收 | 收后一致 |
|---|---|---|---|---|---|
| 满槽：同类 + 异类 | smoke_bomb×1 aid_pack×1 earth_walk×1（3 格） | ["smoke_bomb×2", "earth_camp×1", "aid_pack×1"] | smoke_bomb 收；earth_camp 退：full；aid_pack 收 | [2, 0, 1] | 是 |
| 两件抢最后一槽 | smoke_bomb×1 aid_pack×1（3 格） | ["earth_walk×1", "earth_camp×1"] | earth_walk 收；earth_camp 退：full | [1, 0] | 是 |
| 同一技能三份 | smoke_bomb×1 aid_pack×1（3 格） | ["earth_walk×1", "earth_walk×2", "earth_camp×1"] | earth_walk 收；earth_walk 收；earth_camp 退：full | [1, 2, 0] | 是 |
| 认不出 / 个数 0 | 空（3 格） | ["zz_nobody×1", "smoke_bomb×0", "aid_pack×1"] | zz_nobody 退：unknown；smoke_bomb 退：bad_count；aid_pack 收 | [0, 0, 1] | 是 |
| 开局就关腰带 | 空（0 格） | ["smoke_bomb×1"] | smoke_bomb 退：no_belt | [0] | 是 |

## 其余情形

| 情形 | 结果 |
|---|---|
| 预演后别处塞了一种再收 | stale；新预演：full |
| 中途停腰带 | 探针 paused、空格 0、预演 paused；腰带 aid_pack×2（3 格） |
| 恢复后同号用两次 | 第一次 用了（used 1 次），第二次回放；体力 2 → 3；剩 1 |
| 开局就关腰带 | 探针 no_belt、空格 0；固有技能 照用 |
