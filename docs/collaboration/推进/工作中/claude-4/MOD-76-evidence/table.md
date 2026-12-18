Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

# MOD-76 百草囊首笔有效治疗加成（L2-11 演练与原战斗，MOD-36 之上）

## 开关

| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|---|
| pouch.mix_heal | MOD-76 | 06P1 | true | ["MOD-36"] | mod76 (switch only; the practice keeps its own record) | true |

## 调用点

- fight preview (soup or not): the three opening parts → `Mod76Mix.look(state, cfg, soup)`
- the fight confirm (auto opening, no popup in the fight) → `Mod76Mix.fight(state, cfg, rec, {soup, row, id, look})`
- eating raw / soup choice (unchanged) → `Mod36Soup.eat / Mod36Soup.look with cfg.c36`
- save / load → `Mod76Run.save / restore`
- 宿主需要：fight(opts) takes mix: false → plan.p1 = 0 (the shield, the soup, the pieces used and the seeds kept stay as they are)（P07GardenerSeedPractice.fight builds plan.p1 from pouch() and plays at once (core/run/faith/p07_gardener_seed_practice.gd)）

## 种类档（持 06P1，不熬汤，敌 60 / 1 秒，4.5 秒）

| 种类 | 开关 | 盾 | p1（原档） | 原因 | 第一笔实回 | 加成实回 | 结束生命 / 上限 |
|---|---|---|---|---|---|---|---|
| 1 | 开 | 3 | 0（0） | — | 3.0 秒 45.0（item） | 0.0 | 28.0 / 220.0 |
| 1 | 关 | 3 | 0（0） | disabled | 3.0 秒 45.0（item） | 0.0 | 28.0 / 220.0 |
| 2 | 开 | 6 | 4（4） | — | 3.0 秒 45.0（item） | 4.0 | 35.0 / 220.0 |
| 2 | 关 | 6 | 0（4） | disabled | 3.0 秒 45.0（item） | 0.0 | 31.0 / 220.0 |
| 3 | 开 | 9 | 8（8） | — | 3.0 秒 45.0（item） | 8.0 | 42.0 / 220.0 |
| 3 | 关 | 9 | 0（8） | disabled | 3.0 秒 45.0（item） | 0.0 | 34.0 / 220.0 |
| 4 | 开 | 12 | 12（12） | — | 3.0 秒 45.0（item） | 12.0 | 49.0 / 220.0 |
| 4 | 关 | 12 | 0（12） | disabled | 3.0 秒 45.0（item） | 0.0 | 37.0 / 220.0 |

## a1_mix_full 逐笔治疗

| 开关 | 盾 / p1 / 汤 | 治疗（秒 · 量 · 来源） | 加成行（跟在多少之后 · 想要 · 实回 · 之后生命） | 结束生命 / 上限 |
|---|---|---|---|---|
| 开 | 12 / 12 / 0 | 6.0 · 45.0 · item；6.0 · 12.0 · mix | 45.0 · 12.0 · 12.0 · 109.0 | 49.0 / 220.0 |
| 关 | 12 / 0 / 0 | 6.0 · 45.0 · item | — | 37.0 / 220.0 |

## a1_soup_mix 逐笔治疗

| 开关 | 盾 / p1 / 汤 | 治疗（秒 · 量 · 来源） | 加成行（跟在多少之后 · 想要 · 实回 · 之后生命） | 结束生命 / 上限 |
|---|---|---|---|---|
| 开 | 9 / 8 / 24 | 2.0 · 24.0 · soup；2.0 · 8.0 · mix；3.0 · 45.0 · item | 24.0 · 8.0 · 8.0 · 141.0 | 126.0 / 220.0 |
| 关 | 9 / 0 / 24 | 2.0 · 24.0 · soup；3.0 · 45.0 · item | — | 118.0 / 220.0 |

## 带汤（n4，持 06S1 / 06P1 / 06P2，汤 = 亲采梨 + 红果串）× 开关

| 开关 | 结果 | 种类 / 盾 / p1 / 汤 | 留下的种类 | 没记的种类 | 用牌 | 场次 | 汤实回 | 加成实回 |
|---|---|---|---|---|---|---|---|---|
| 全开 | 开战 | 3 / 9 / 8 / 24 | ["mountain_pear", "red_berry_cluster"] | [] | 1 | 1 | 24.0 | 8.0 |
| 关加成 | 开战 | 3 / 9 / 0 / 24 | ["mountain_pear", "red_berry_cluster"] | [] | 1 | 1 | 24.0 | 0.0 |
| 关留籽（MOD-36） | 开战 | 1 / 3 / 0 / 24 | [] | ["mountain_pear", "red_berry_cluster"] | 1 | 1 | 24.0 | 0.0 |
| 关留籽 + 关加成 | 开战 | 1 / 3 / 0 / 24 | [] | ["mountain_pear", "red_berry_cluster"] | 1 | 1 | 24.0 | 0.0 |
| 关汤（MOD-36） | 拒：soup_off | — | — | — | 0 | 0 | — | — |

