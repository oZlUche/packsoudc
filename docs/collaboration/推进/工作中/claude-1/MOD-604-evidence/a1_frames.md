# MOD-604 真实输入逐步记录

自然样例：老玩家存档（万神院、自然之神、声望 100、【禁用】1 级），开局屏「preset_offense」，种子 2，开局质变拿【初种】，路径 [2, 12, 3]。
「【直接置位】」= 初种阶段 1 + 待选（自然路线这套出装每场新生 0 层，长不到）；「方法调用」= 不是引擎输入。重选 / 跳过 / 禁用列 = [用过, 剩]。

| 趟 | 步 | 输入与说明 | 窗开 | 这一批 | current | 欠 | 普通次数 | 初种 阶段/点数/待选 | 重选 跳过 禁用 | picked 信号 | 新实例 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| cached_keep | 普通选牌弹出 |  | true | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 2 | 0 | 0 / 0 / false | [0, 4] [0, 4] [0, 0] | [] | {  } |
| cached_keep | 收起 | 按键 Esc | false | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 2 | 0 | 0 / 0 / false | [0, 4] [0, 4] [0, 0] | [] | {  } |
| cached_keep | 【直接置位】初种待选 | 【直接置位】阶段 1 + 待选 | false | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 3 | 0 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | [] | {  } |
| cached_keep | 点等级格重开 | 鼠标点等级格 | true | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 3 | 0 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | [] | {  } |
| cached_keep | 点普通第 1 张 | 鼠标点第 1 张（card_hp_pct） | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_keep | 点 Reroll 键 | Reroll 键 disabled=true | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_keep | 点 Skip 键 | Skip 键 disabled=true | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_keep | 点 Remove 键 | Remove 键不在（visible false） | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_keep | 收起再重开 | 按键 Esc；鼠标点等级格 | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_keep | 点「继续培育」 | 鼠标点第 1 张（god_nature_seed_keep） | true | card_regen, god_nature_food_sense, card_hp_pct | normal | 1 | 1 | 1 / 0 / false | [0, 4] [0, 4] [0, 0] | ["card_hp_pct", "god_nature_seed_keep"] | {  } |
| cached_keep | 往后走（方法调用） | 往后 4 步（方法调用）：[[19, "rest", 1, 0], [10, "battle", 1, 0], [11, "battle", 1, 0], [19, "rest", 1, 0]] | false |  |  | 0 | 4 | 1 / 0 / false | [0, 4] [0, 4] [0, 0] | ["card_hp_pct", "god_nature_seed_keep", "card_regen", "god_nature_food_sense", "card_crit_damage"] | { 22: ["board", "fire_crystal_low"], 20: ["board", "crystal_shards"], 21: ["board", "crystal_shards"], 32: ["board", "bag_leather"], 39: ["board", "longbow"], 35: ["board", "bandage"], 37: ["board", "prism_crystal"], 38: ["board", "frost_gland"], 40: ["board", "salve"] } |
| cached_pick | 普通选牌弹出 |  | true | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 2 | 0 | 0 / 0 / false | [0, 4] [0, 4] [0, 0] | [] | {  } |
| cached_pick | 收起 | 按键 Esc | false | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 2 | 0 | 0 / 0 / false | [0, 4] [0, 4] [0, 0] | [] | {  } |
| cached_pick | 【直接置位】初种待选 | 【直接置位】阶段 1 + 待选 | false | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 3 | 0 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | [] | {  } |
| cached_pick | 点等级格重开 | 鼠标点等级格 | true | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 3 | 0 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | [] | {  } |
| cached_pick | 点普通第 1 张 | 鼠标点第 1 张（card_hp_pct） | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_pick | 点 Reroll 键 | Reroll 键 disabled=true | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_pick | 点 Skip 键 | Skip 键 disabled=true | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_pick | 点 Remove 键 | Remove 键不在（visible false） | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_pick | 收起再重开 | 按键 Esc；鼠标点等级格 | true | god_nature_seed_keep, god_nature_seed_pick | seed | 2 | 1 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | ["card_hp_pct"] | {  } |
| cached_pick | 点「采摘」 | 鼠标点第 2 张（god_nature_seed_pick） | true | card_regen, god_nature_food_sense, card_hp_pct | normal | 1 | 1 | -1 / 0 / false | [0, 4] [0, 4] [0, 0] | ["card_hp_pct", "god_nature_seed_pick"] | { 16: ["ground", "viper_gland"] } |
| cached_pick | 往后走（方法调用） | 往后 4 步（方法调用）：[[19, "rest", -1, 0], [10, "battle", -1, 0], [11, "battle", -1, 0], [19, "rest", -1, 0]] | false |  |  | 0 | 4 | -1 / 0 / false | [0, 4] [0, 4] [0, 0] | ["card_hp_pct", "god_nature_seed_pick", "card_regen", "god_nature_food_sense", "card_crit_damage"] | { 23: ["board", "fire_crystal_low"], 21: ["board", "crystal_shards"], 22: ["board", "crystal_shards"], 33: ["board", "bag_leather"], 40: ["board", "longbow"], 36: ["board", "bandage"], 38: ["board", "prism_crystal"], 39: ["board", "frost_gland"], 41: ["board", "salve"] } |
| undrawn | 最后一步之前 |  | false |  |  | 0 | 0 | 0 / 0 / false | [0, 4] [0, 4] [0, 0] | [] | {  } |
| undrawn | 点地图上的点走过去 | 【直接置位】阶段 1 + 待选；鼠标点地图上的点 3；走到后：选牌开着，屏 EVENT；界面收尾（方法调用，事件选第一个能选的） | true | god_nature_seed_keep, god_nature_seed_pick | seed | 3 | 0 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | [] | { 14: ["board", "bag_leather"], 15: ["board", "magic_staff"] } |
| undrawn | 收起再重开 | 按键 Esc；鼠标点等级格 | true | god_nature_seed_keep, god_nature_seed_pick | seed | 3 | 0 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | [] | { 14: ["board", "bag_leather"], 15: ["board", "magic_staff"] } |
| undrawn | 点「继续培育」 | 鼠标点第 1 张（god_nature_seed_keep） | true | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 2 | 0 | 1 / 0 / false | [0, 4] [0, 4] [0, 0] | ["god_nature_seed_keep"] | { 14: ["board", "bag_leather"], 15: ["board", "magic_staff"] } |
| undrawn | 点普通第 1 张 | 鼠标点第 1 张（card_hp_pct） | true | card_regen, god_nature_food_sense, card_hp_pct | normal | 1 | 1 | 1 / 0 / false | [0, 4] [0, 4] [0, 0] | ["god_nature_seed_keep", "card_hp_pct"] | { 14: ["board", "bag_leather"], 15: ["board", "magic_staff"] } |
| double | 最后一步之前 |  | false |  |  | 0 | 0 | 0 / 0 / false | [0, 4] [0, 4] [0, 0] | [] | {  } |
| double | 点地图上的点走过去 | 【直接置位】阶段 1 + 待选；鼠标点地图上的点 3；走到后：选牌开着，屏 EVENT；界面收尾（方法调用，事件选第一个能选的） | true | god_nature_seed_keep, god_nature_seed_pick | seed | 3 | 0 | 1 / 0 / true | [0, 4] [0, 4] [0, 0] | [] | { 14: ["board", "bag_leather"], 15: ["board", "magic_staff"] } |
| double | 「采摘」上双击 | 鼠标双击第 2 张（god_nature_seed_pick） | true | card_hp_pct, card_stamina_flat, god_nature_sow | normal | 2 | 0 | -1 / 0 / false | [0, 4] [0, 4] [0, 0] | ["god_nature_seed_pick"] | { 14: ["board", "bag_leather"], 15: ["board", "magic_staff"], 16: ["ground", "viper_gland"] } |

截图：cached_keep_open, cached_keep_reopen, cached_keep_seed_batch, cached_keep_seed_reopen, cached_keep_done, cached_pick_open, cached_pick_reopen, cached_pick_seed_batch, cached_pick_seed_reopen, cached_pick_done, undrawn_arrive, undrawn_seed_first, undrawn_normal_after, undrawn_done, double_arrive, double_seed_first, double_double
