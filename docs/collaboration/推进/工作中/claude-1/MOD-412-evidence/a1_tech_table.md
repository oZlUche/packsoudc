## MOD-412 科技等级 → 生成产物

原表：科技 18 个、39 级，生成 37 份 JSON；逐项对照 259 项，不一致 0、缺 0、多 0；镜像等级表 39 行。

### 一 原表逐级

| 科技 | 构件 | 级 | 钱 | 见识 | 材料 | 效果参数 | 增益 ID（引用位次） | 生成对上 |
|---|---|---|---|---|---|---|---|---|
| pack | tech_run_buff | 1 | 0 | 1 | — | {"percent":20.0} | tech_pack_1（1） | 是 |
| pack | tech_run_buff | 2 | 0 | 2 | — | {"percent":30.0} | tech_pack_2（2） | 是 |
| pack | tech_run_buff | 3 | 0 | 3 | — | {"percent":50.0} | tech_pack_3（3） | 是 |
| safe_box | tech_safe_size | 1 | 300 | 0 | — | — | — | 是 |
| safe_box | tech_safe_size | 2 | 600 | 0 | nail_keg×1、steel_ingot×1、silk_bolt×1 | — | — | 是 |
| warehouse | warehouse_pages | 1 | 100 | 0 | — | — | — | 是 |
| warehouse | warehouse_pages | 2 | 200 | 0 | — | — | — | 是 |
| warehouse | warehouse_pages | 3 | 400 | 0 | — | — | — | 是 |
| warehouse | warehouse_pages | 4 | 600 | 0 | steel_ingot×2 | — | — | 是 |
| warehouse | warehouse_pages | 5 | 900 | 0 | hardwood_plank×2、steel_ingot×3、nail_keg×1 | — | — | 是 |
| warehouse | warehouse_pages | 6 | 1300 | 0 | hardwood_plank×3、rivet_box×2、steel_ingot×4、mithril_ingot×2 | — | — | 是 |
| endurance | tech_run_buff | 1 | 200 | 0 | — | {"amount":1.0,"percent":0.0} | tech_endurance_1（1） | 是 |
| endurance | tech_run_buff | 2 | 500 | 0 | — | {"amount":2.0,"percent":0.0} | tech_endurance_2（2） | 是 |
| undaunted | tech_run_buff | 1 | 800 | 0 | hardwood_plank×2、steel_ingot×2、bone_dice×1 | — | tech_undaunted_1（1） | 是 |
| sinew | tech_run_buff | 1 | 300 | 0 | — | {"amount":10.0,"mode":"MULT"} | tech_sinew_1（1） | 是 |
| sinew | tech_run_buff | 2 | 700 | 0 | — | {"amount":20.0,"mode":"MULT"} | tech_sinew_2（2） | 是 |
| sinew | tech_run_buff | 3 | 1200 | 0 | copper_ingot×2、bonesplit_claw×1 | {"amount":30.0,"mode":"MULT"} | tech_sinew_3（3） | 是 |
| hauling | tech_run_buff | 1 | 300 | 0 | — | {"amount":0.0,"percent":15.0} | tech_hauling_1（1） | 是 |
| hauling | tech_run_buff | 2 | 700 | 0 | beast_hide×1、rope_coil×2 | {"amount":0.0,"percent":30.0} | tech_hauling_2（2） | 是 |
| hauling | tech_run_buff | 3 | 1200 | 0 | tanned_leather×2、hardwood_plank×1、thunder_plume×2 | {"amount":0.0,"percent":50.0} | tech_hauling_3（3） | 是 |
| board_rows | tech_board_size | 1 | 1500 | 0 | tanned_leather×2、rope_coil×2、molten_scale×1 | — | — | 是 |
| board_rows | tech_board_size | 2 | 3000 | 0 | tanned_leather×3、hardwood_plank×2、rivet_box×2、tapestry×1、unclotting_blood×1 | — | — | 是 |
| board_cols | tech_board_size | 1 | 1500 | 0 | tanned_leather×2、rope_coil×2、permafrost_marrow×1 | — | — | 是 |
| board_cols | tech_board_size | 2 | 3000 | 0 | tanned_leather×3、hardwood_plank×2、rivet_box×2、tapestry×1、miasma_source×1 | — | — | 是 |
| scouting | tech_run_buff | 1 | 0 | 2 | — | {"range":3.0} | tech_scouting_1（1） | 是 |
| thorough_search | tech_run_buff | 1 | 0 | 1 | — | — | tech_thorough_search_1（1） | 是 |
| thorough_search | tech_run_buff | 2 | 0 | 2 | — | {"amount":2.0} | tech_thorough_search_2（2） | 是 |
| bargain | tech_run_buff | 1 | 0 | 1 | — | {"factor":0.9} | tech_bargain_1（1） | 是 |
| market | tech_facility | 1 | 0 | 2 | — | — | — | 是 |
| market | tech_facility | 2 | 0 | 3 | — | — | — | 是 |
| smithy | tech_facility | 1 | 0 | 1 | — | — | — | 是 |
| smithy | tech_facility | 2 | 0 | 3 | — | — | — | 是 |
| mithril_smelting | tech_recipes | 1 | 0 | 2 | — | — | — | 是 |
| staffcraft | tech_recipes | 1 | 0 | 1 | — | — | — | 是 |
| staffcraft | tech_recipes | 2 | 0 | 2 | — | — | — | 是 |
| staffcraft | tech_recipes | 3 | 0 | 3 | — | — | — | 是 |
| shop_refresh | tech_run_buff | 1 | 0 | 2 | — | {"times":1.0} | tech_shop_refresh_1（1） | 是 |
| level_remove | tech_run_buff | 1 | 0 | 2 | — | {"times":1.0} | tech_level_remove_1（1） | 是 |
| level_remove | tech_run_buff | 2 | 0 | 3 | — | {"times":2.0} | tech_level_remove_2（2） | 是 |

导出时等于默认值而省略的参数（已按效果脚本默认值补回再比）：tech_endurance_1.json ["percent","amount"]；tech_endurance_2.json ["percent"]；tech_bargain_1.json ["factor"]；tech_shop_refresh_1.json ["times"]；tech_level_remove_1.json ["times"]

### 二 改坏的副本

| 样例 | 问题 | 定位（表/科技/级） | build 空 | f 残留科技数 | 直接 generate 份数 |
|---|---|---|---|---|---|
| 材料中英分隔混写 | 无 | — | 否 | 18 | 37 |
| 材料缺冒号 | 等级/undaunted 第 1 级：材料看不懂（写成「道具 id: 件数」，件数是正整数）：steel_ingot 2 | 等级/undaunted/1 | 是 | 18 | 37 |
| 合法空材料 | 无 | — | 否 | 18 | 37 |
| 重复级 | 等级/pack 第 2 级：这一级写了两行 | 等级/pack/2 | 是 | 18 | 37 |
| 缺级 | 等级/pack：级号得从 1 起连续，第 2 级缺了 | 等级/pack/ | 是 | 18 | 36 |
| 无节点等级 | 等级/mod412_ghost 第 1 级：节点表里没有 mod412_ghost | 等级/mod412_ghost/1 | 是 | 18 | 37 |
| 坏参数 | 等级/pack 第 1 级 的效果参数 不是 JSON 对象：{percent:  | 等级/pack/1 | 是 | 18 | 37 |

资产指纹前后一致（没写回、没删）：是
