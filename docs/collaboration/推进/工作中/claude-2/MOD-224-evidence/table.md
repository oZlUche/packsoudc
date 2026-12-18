# MOD-224 对照表

命令：`godot --headless --path . --script res://tools/mod_224_offer_actions.gd -- --table`（退出 0）。每行各开一局（同种子 3，刷新 2、跳过 2、移除 1，升到 3 级、跳过开局质变）。

| 情形 | 走法 | 回答 | 供选 | 已用 刷/删/跳 | 抽牌计数 | 这一轮 普/质 | 禁选表 |
|---|---|---|---|---|---|---|---|
| 起点（已摆第一批） |  |  | card_stamina_flat card_vitality card_next_search | 0/0/0 | 1 | 0,1 |  |
| reroll | MOD-224 | 成 | card_carry card_hp_flat card_stamina_pct | 1/0/0 | 2 | 0,1 |  |
| reroll · 同号再交 | MOD-224 | 成（重放） | card_carry card_hp_flat card_stamina_pct | 1/0/0 | 2 | 0,1 |  |
| reroll | 原入口 | 成 | card_carry card_hp_flat card_stamina_pct | 1/0/0 | 2 | 0,1 |  |
| reroll · 再点一次 | 原入口 | 成 | card_rest card_next_search card_regen | 2/0/0 | 3 | 0,1 |  |
| remove | MOD-224 | 成 | card_stamina_flat card_carry card_next_search | 0/1/0 | 2 | 0,1 | card_vitality |
| remove · 同号再交 | MOD-224 | 成（重放） | card_stamina_flat card_carry card_next_search | 0/1/0 | 2 | 0,1 | card_vitality |
| remove | 原入口 | 成 | card_stamina_flat card_carry card_next_search | 0/1/0 | 2 | 0,1 | card_vitality |
| remove · 再点一次 | 原入口 | 否 | card_stamina_flat card_carry card_next_search | 0/1/0 | 2 | 0,1 | card_vitality |
| skip | MOD-224 | 成 |  | 0/0/1 | 1 | 1,1 |  |
| skip · 同号再交 | MOD-224 | 成（重放） |  | 0/0/1 | 1 | 1,1 |  |
| skip | 原入口 | 成 |  | 0/0/1 | 1 | 1,1 |  |
| skip · 再点一次 | 原入口 | 成 |  | 0/0/2 | 2 | 2,1 |  |
| 没摆出来就刷新 | MOD-224 | mod224:not_drawn |  | 0/0/0 | 0 | 0,1 |  |
| 没摆出来就刷新 | 原入口 | 成 | card_carry card_hp_flat card_stamina_pct | 1/0/0 | 2 | 0,1 |  |
| 刷新后拿旧请求删第 3 张 | MOD-224 | mod224:stale | card_carry card_hp_flat card_stamina_pct | 1/0/0 | 2 | 0,1 |  |
| 刷新后拿旧请求删第 3 张 | 原入口 | 成 | card_carry card_hp_flat card_rest | 1/1/0 | 3 | 0,1 | card_stamina_pct |
| 暂停时跳过 | MOD-224 | mod224:paused | （模块暂停） | | | | |
| 恢复后跳过 | MOD-224 | 成 |  | 0/0/1 | 1 | 1,1 |  |
| 停刷新 | MOD-224 | mod224:off | card_stamina_flat card_vitality card_next_search | 0/0/0 | 1 | 0,1 |  |
| 停刷新后正常选第 1 张 | 原选牌 | 成 |  | 0/0/0 | 1 | 1,1 |  |
隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
