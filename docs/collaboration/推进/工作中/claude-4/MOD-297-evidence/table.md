# MOD-297 遭遇强度与实际候选敌人

free_mode 开局，章节池 standard_ruins。工具：`tools/mod_297_enemy_pick.gd`。

战斗点 38 个，预置与生成口径复演不同 0 个。

## 生成时固定的敌人

| 种子 | 点 | 类型 | 危险 | 原始档 | 池内档 | 候选行 | 取最近 | 复演实抽 | 原 pick | 下一随机值同 | 预置敌人 / 档 | 同预置 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 4 | 0 | core | 0 | 3 | 3 | 4 | 否 | warden | warden | 是 | warden / 3 | 是 |
| 4 | 2 | battle | 0 | 0 | 0 | 13 | 否 | raider | raider | 是 | raider / 0 | 是 |
| 4 | 13 | elite | 0 | 1 | 1 | 21 | 否 | apprentice_mage | apprentice_mage | 是 | apprentice_mage / 1 | 是 |
| 4 | 21 | battle | 0 | 1 | 1 | 18 | 否 | brute | brute | 是 | brute / 1 | 是 |
| 4 | 22 | battle | 0 | 1 | 1 | 18 | 否 | marksman | marksman | 是 | marksman / 1 | 是 |
| 4 | 26 | battle | 0 | 1 | 1 | 18 | 否 | apprentice_mage | apprentice_mage | 是 | apprentice_mage / 1 | 是 |
| 4 | 32 | battle | 0 | 1 | 1 | 13 | 否 | witch_doctor | witch_doctor | 是 | witch_doctor / 1 | 是 |
| 4 | 37 | elite | 2 | 4 | 3 | 19 | 否 | magus | magus | 是 | magus / 3 | 是 |
| 4 | 41 | battle | 0 | 1 | 1 | 13 | 否 | brute | brute | 是 | brute / 1 | 是 |
| 4 | 42 | battle | 0 | 2 | 2 | 21 | 否 | tracker | tracker | 是 | tracker / 2 | 是 |
| 4 | 44 | battle | 0 | 2 | 2 | 21 | 否 | witch_doctor | witch_doctor | 是 | witch_doctor / 2 | 是 |
| 11 | 0 | core | 0 | 3 | 3 | 4 | 否 | core_guardian | core_guardian | 是 | core_guardian / 3 | 是 |
| 11 | 1 | elite | 0 | 1 | 1 | 15 | 否 | frost_toad | frost_toad | 是 | frost_toad / 1 | 是 |
| 11 | 4 | battle | 0 | 0 | 0 | 13 | 否 | raider | raider | 是 | raider / 0 | 是 |
| 11 | 8 | battle | 0 | 0 | 0 | 13 | 否 | tusk_boar | tusk_boar | 是 | tusk_boar / 0 | 是 |
| 11 | 13 | battle | 0 | 0 | 0 | 15 | 否 | frost_wisp | frost_wisp | 是 | frost_wisp / 0 | 是 |
| 11 | 15 | battle | 0 | 0 | 0 | 15 | 否 | raider | raider | 是 | raider / 0 | 是 |
| 11 | 24 | battle | 0 | 1 | 1 | 18 | 否 | shield_wall | shield_wall | 是 | shield_wall / 1 | 是 |
| 11 | 31 | elite | 2 | 4 | 3 | 20 | 否 | frost_mane | frost_mane | 是 | frost_mane / 3 | 是 |
| 11 | 33 | battle | 0 | 1 | 1 | 13 | 否 | warden | warden | 是 | warden / 1 | 是 |
| 11 | 37 | battle | 0 | 1 | 1 | 13 | 否 | assassin | assassin | 是 | assassin / 1 | 是 |
| 11 | 38 | elite | 2 | 4 | 3 | 19 | 否 | miasma_spider | miasma_spider | 是 | miasma_spider / 3 | 是 |
| 11 | 46 | elite | 0 | 3 | 3 | 19 | 否 | adept_mage | adept_mage | 是 | adept_mage / 3 | 是 |
| 14 | 0 | core | 0 | 3 | 3 | 4 | 否 | warden | warden | 是 | warden / 3 | 是 |
| 14 | 3 | battle | 0 | 0 | 0 | 13 | 否 | smuggler | smuggler | 是 | smuggler / 0 | 是 |
| 14 | 5 | elite | 0 | 1 | 1 | 15 | 否 | assassin | assassin | 是 | assassin / 1 | 是 |
| 14 | 6 | battle | 0 | 0 | 0 | 13 | 否 | tusk_boar | tusk_boar | 是 | tusk_boar / 0 | 是 |
| 14 | 14 | battle | 0 | 0 | 0 | 15 | 否 | static_wisp | static_wisp | 是 | static_wisp / 0 | 是 |
| 14 | 15 | battle | 0 | 0 | 0 | 15 | 否 | butcher | butcher | 是 | butcher / 0 | 是 |
| 14 | 20 | battle | 0 | 0 | 0 | 15 | 否 | raider | raider | 是 | raider / 0 | 是 |
| 14 | 21 | battle | 0 | 0 | 0 | 15 | 否 | butcher | butcher | 是 | butcher / 0 | 是 |
| 14 | 26 | battle | 0 | 1 | 1 | 18 | 否 | berserker | berserker | 是 | berserker / 1 | 是 |
| 14 | 28 | battle | 0 | 1 | 1 | 18 | 否 | berserker | berserker | 是 | berserker / 1 | 是 |
| 14 | 31 | elite | 0 | 2 | 2 | 25 | 否 | static_wisp | static_wisp | 是 | static_wisp / 2 | 是 |
| 14 | 34 | elite | 2 | 4 | 3 | 20 | 否 | warden | warden | 是 | warden / 3 | 是 |
| 14 | 36 | battle | 0 | 1 | 1 | 13 | 否 | lightning_spirit | lightning_spirit | 是 | lightning_spirit / 1 | 是 |
| 14 | 40 | battle | 0 | 1 | 1 | 13 | 否 | marksman | marksman | 是 | marksman / 1 | 是 |
| 14 | 48 | elite | 0 | 3 | 3 | 19 | 否 | miasma_spider | miasma_spider | 是 | miasma_spider / 3 | 是 |

## 探索途中才造的敌人（种子 4 第一个搜索点，as_type = search）

| 步数 | 搜索次数 | 步数加档 | 搜索加档 | 封顶 | 原始档 | 池内档 | 候选行 | 复演实抽 | 原 pick | 对账 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | 0 | 0 | 0 | — | 0 | 0 | 13 | tracker | tracker | 无差 |
| 11 | 3 | 0 | 0 | — | 0 | 0 | 13 | tracker | tracker | 无差 |
| 12 | 4 | 1 | 1 | — | 2 | 2 | 13 | tracker | tracker | 无差 |
| 24 | 8 | 2 | 1 | 搜 | 3 | 3 | 2 | shock_eel | shock_eel | 无差 |
| 36 | 12 | 2 | 1 | 步 | 3 | 3 | 2 | shock_eel | shock_eel | 无差 |
