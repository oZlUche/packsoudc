# MOD-123 普通与精英宝箱的开箱交接（free_mode 种子 7；普通箱 = 改两个普通搜索点，精英箱 = 原 place_elite 档 3、必出 knife、多给 cleaver）

## 调用点

- look：chest screen before the lock hold (NodeEvents.chest_hold_seconds / _arrive_chest / offer_chest)
- open：NodeEvents.open_chest — request id from the lock screen; chest table from the chapter's node rules when the rules copy has none
- capture：RunState.to_dict: events.search_haul -> chest session snapshot
- restore：RunState.from_dict: before _offer_loot(search_haul); failed restore falls back to _offer_loot
- close：NodeEvents.pause_search — request id from the chest haul screen

## 各开关下开箱

| 开关 | 箱 | 预查 | 档（预报 / 实际） | 件数（范围） | 必出 | 收获 | UID |
|---|---|---|---|---|---|---|---|
| 全开 | 普通 A | 能开 | 0 / 0 | 2（[2, 3]） | [] | magus_staff, linen_bolt | [4, 5] |
| 全开 | 普通 B | 能开 | 1 / 1 | 4（[3, 4]） | [] | bloodlust_bracer, beeswax, greatsword, beast_claw | [4, 5, 6, 7] |
| 全开 | 精英 | 能开 | 3 / 3 | 4（[1, 2]） | ["knife", "cleaver"] | bandage_roll, copper_ore, knife, cleaver | [4, 5, 6, 7] |
| map.chest=false | 普通 A | 拒：off:chest | 0 / — | — | — | — | — |
| map.chest=false | 普通 B | 拒：off:chest | 1 / — | — | — | — | — |
| map.chest=false | 精英 | 能开 | 3 / 3 | 4（[1, 2]） | ["knife", "cleaver"] | bandage_roll, copper_ore, knife, cleaver | [4, 5, 6, 7] |
| map.chest=false 且没给原表 | 普通 A | 拒：off:chest | -1 / — | — | — | — | — |
| map.chest=false 且没给原表 | 普通 B | 拒：off:chest | -1 / — | — | — | — | — |
| map.chest=false 且没给原表 | 精英 | 拒：no_table | 3 / — | — | — | — | — |
| map.elite_chest=false | 普通 A | 能开 | 0 / 0 | 2（[2, 3]） | [] | magus_staff, linen_bolt | [4, 5] |
| map.elite_chest=false | 普通 B | 能开 | 1 / 1 | 4（[3, 4]） | [] | bloodlust_bracer, beeswax, greatsword, beast_claw | [4, 5, 6, 7] |
| map.elite_chest=false | 精英 | 拒：off:elite_chest | 3 / — | — | — | — | — |
| map.search=false | 普通 A | 能开 | 0 / 0 | 2（[2, 3]） | [] | magus_staff, linen_bolt | [4, 5] |
| map.search=false | 普通 B | 能开 | 1 / 1 | 4（[3, 4]） | [] | bloodlust_bracer, beeswax, greatsword, beast_claw | [4, 5, 6, 7] |
| map.search=false | 精英 | 能开 | 3 / 3 | 4（[1, 2]） | ["knife", "cleaver"] | bandage_roll, copper_ore, knife, cleaver | [4, 5, 6, 7] |
| map.chest="yes" | 普通 A | 拒：off:invalid | 0 / — | — | — | — | — |
| map.chest="yes" | 普通 B | 拒：off:invalid | 1 / — | — | — | — | — |
| map.chest="yes" | 精英 | 能开 | 3 / 3 | 4（[1, 2]） | ["knife", "cleaver"] | bandage_roll, copper_ore, knife, cleaver | [4, 5, 6, 7] |

## 其余情形

| 情形 | 结果 |
|---|---|
| 同图双箱：先 A 后 B 与先 B 后 A | A 同、B 同 |
| 开箱同号两次 | 第二次回放，UID 同 |
| 换号再开 | opened |
| 开箱后两轮存读 | 接回；UID 原样；能再搜：false；再开：opened |
| 原流程开箱后存读 | 会话没了，待拾取 2 件 |
| 开着普通搜索时开箱 | busy |
