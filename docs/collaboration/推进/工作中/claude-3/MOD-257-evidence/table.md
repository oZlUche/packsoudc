# MOD-257 证据表（火之躯，倍率 1.5，单包 10 点）

| 包 | 条件 | 分类 | 结果 | 护甲变化 | 实扣生命 | 原事件 immune |
|---|---|---|---|---|---|---|
| 火 | — | immune | immune（取消） | 0 | 0 | 是 |
| 冰 | — | boosted | hit | 0 | 15 | 否 |
| 雷 | — | boosted | hit | 0 | 15 | 否 |
| 毒 | — | boosted | hit | 0 | 15 | 否 |
| 物理 | — | none | hit | 0 | 10 | 否 |
| 火（真实伤害） | — | none | hit | 0 | 10 | 否 |
| 冰 | 易伤 +20% | boosted | hit | 0 | 18 | 否 |
| 火 | 易伤 +20% | immune | immune | 0 | 0 | 是 |
| 冰 | 护甲 5 | boosted | hit | −5 | 10 | 否 |
| 火 | 护甲 5 | immune | immune | 0 | 0 | 是 |
| 物理 | 护甲 50 | none | absorbed_all | −10 | 0 | 否 |

施印：灼伤（火）aura_immune；冰寒 applies；按 id 免疫 buff_immune。
实战（种子 2571）：原版小刀全 none；火改型全 immune、木桩 400/400；冰改型全 boosted ×1.5。

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_257_body`，41 项全过，退出码 0。
