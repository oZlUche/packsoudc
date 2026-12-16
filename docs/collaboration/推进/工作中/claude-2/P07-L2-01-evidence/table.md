# P07-L2-01 对照表

命令：`godot --headless --path . --script res://tools/p07/p07_hunt_split.gd -- --table`（代码 `5e1957b67`，退出码 0）。数字全部由真实狩猎恩赐与真实对战算出；借物对照与 A2 边界是构造的命中序列。

## 数字（真实狩猎恩赐第 0 部分）

间隔 0.5 秒 · 第一档 3 点 · 第二档 6 点 · 削弱 10% / 20% · 暴露 5% / 10%

## 借物对照（构造命中，P07HuntSplit.judge）

| 对手 | 打法 | 档位（时间 点数 决定 目标 前→后） | 战后各项 | 发现 |
| --- | --- | --- | --- | --- |
| a1 | armor（专拆） | 3.0s 第3点 stage1 armor 100→90<br>6.0s 第6点 original armor 90→80 (no_split) | armor 100→80 | false |
| a1 | armor → regen | 3.0s 第3点 stage1 armor 100→90<br>6.0s 第6点 replace regen 10→9 | armor 100→90, regen 10→9 | true |
| a1 | regen → armor | 3.0s 第3点 stage1 regen 10→9<br>6.0s 第6点 replace armor 100→90 | regen 10→9, armor 100→90 | true |
| a1 | regen（专拆） | 3.0s 第3点 stage1 regen 10→9<br>6.0s 第6点 original regen 9→8 (no_split) | regen 10→8 | false |
| a1 | regen → tempo | 3.0s 第3点 stage1 regen 10→9<br>6.0s 第6点 replace tempo 0→3 | regen 10→9, tempo 0→3 | true |
| a1 | tempo → regen | 3.0s 第3点 stage1 tempo 0→3<br>6.0s 第6点 replace regen 10→9 | tempo 0→3, regen 10→9 | true |
| a1_bare | armor（专拆） | 3.0s 第3点 stage1 armor 0→0<br>6.0s 第6点 original armor 0→0 (no_split) | armor 0→0 | false |
| a1_bare | armor → regen | 3.0s 第3点 stage1 armor 0→0<br>6.0s 第6点 replace regen 10→9 | armor 0→0, regen 10→9 | true |
| a1_bare | regen → armor | 3.0s 第3点 stage1 regen 10→9<br>6.0s 第6点 replace armor 0→0 | regen 10→9, armor 0→0 | false |
| a1_bare | regen（专拆） | 3.0s 第3点 stage1 regen 10→9<br>6.0s 第6点 original regen 9→8 (no_split) | regen 10→8 | false |
| a1_bare | regen → tempo | 3.0s 第3点 stage1 regen 10→9<br>6.0s 第6点 replace tempo 0→3 | regen 10→9, tempo 0→3 | true |
| a1_bare | tempo → regen | 3.0s 第3点 stage1 tempo 0→3<br>6.0s 第6点 replace regen 10→9 | tempo 0→3, regen 10→9 | true |

## 真实对战（演练对手，种子 20261216，30 秒）

| 对手 | 打法 | 有效点 / 不算 | 档位 | 战后各项 | 结局 | 发现 |
| --- | --- | --- | --- | --- | --- | --- |
| armored | 推荐（armor） | 17 / { "zero": 16 } | 17.1s 第3点 stage1 armor 0→0<br>19.8s 第6点 original armor 0→0 (no_split) | armor 0→0 | 打满 30.0s · 对手剩 295 | false |
| armored | armor（专拆） | 17 / { "zero": 16 } | 17.1s 第3点 stage1 armor 0→0<br>19.8s 第6点 original armor 0→0 (no_split) | armor 0→0 | 打满 30.0s · 对手剩 295 | false |
| armored | armor → regen | 17 / { "zero": 16 } | 17.1s 第3点 stage1 armor 0→0<br>19.8s 第6点 replace regen 10→9 | armor 0→0, regen 10→9 | 打满 30.0s · 对手剩 293.9 | true |
| armored | armor → tempo | 17 / { "zero": 16 } | 17.1s 第3点 stage1 armor 0→0<br>19.8s 第6点 replace tempo 0→3 | armor 0→0, tempo 0→3 | 打满 30.0s · 对手剩 294 | true |
| armored | regen（专拆） | 17 / { "zero": 16 } | 17.1s 第3点 stage1 regen 10→9<br>19.8s 第6点 original regen 9→8 (no_split) | regen 10→8 | 打满 30.0s · 对手剩 285.7 | false |
| armored | regen → armor | 17 / { "zero": 16 } | 17.1s 第3点 stage1 regen 10→9<br>19.8s 第6点 replace armor 0→0 | regen 10→9, armor 0→0 | 打满 30.0s · 对手剩 293.9 | false |
| armored | regen → tempo | 17 / { "zero": 16 } | 17.1s 第3点 stage1 regen 10→9<br>19.8s 第6点 replace tempo 0→3 | regen 10→9, tempo 0→3 | 打满 30.0s · 对手剩 293.7 | true |
| armored | tempo（专拆） | 17 / { "zero": 16 } | 17.1s 第3点 stage1 tempo 0→3<br>19.8s 第6点 original tempo 3→7 (no_split) | tempo 0→7 | 打满 30.0s · 对手剩 297 | false |
| armored | tempo → armor | 17 / { "zero": 16 } | 17.1s 第3点 stage1 tempo 0→3<br>19.8s 第6点 replace armor 0→0 | tempo 0→3, armor 0→0 | 打满 30.0s · 对手剩 295 | false |
| armored | tempo → regen | 17 / { "zero": 16 } | 17.1s 第3点 stage1 tempo 0→3<br>19.8s 第6点 replace regen 10→9 | tempo 0→3, regen 10→9 | 打满 30.0s · 对手剩 293.8 | true |
| regen_tempo | 推荐（regen） | 33 / {  } | 2.7s 第3点 stage1 regen 10→9<br>5.4s 第6点 original regen 9→8 (no_split) | regen 10→8 | 打满 30.0s · 对手剩 273 | false |
| regen_tempo | regen（专拆） | 33 / {  } | 2.7s 第3点 stage1 regen 10→9<br>5.4s 第6点 original regen 9→8 (no_split) | regen 10→8 | 打满 30.0s · 对手剩 273 | false |
| regen_tempo | regen → tempo | 33 / {  } | 2.7s 第3点 stage1 regen 10→9<br>5.4s 第6点 replace tempo 0→3 | regen 10→9, tempo 0→3 | 打满 30.0s · 对手剩 294.5 | true |
| regen_tempo | tempo（专拆） | 33 / {  } | 2.7s 第3点 stage1 tempo 0→3<br>5.4s 第6点 original tempo 3→7 (no_split) | tempo 0→7 | 打满 30.0s · 对手剩 297 | false |
| regen_tempo | tempo → regen | 33 / {  } | 2.7s 第3点 stage1 tempo 0→3<br>5.4s 第6点 replace regen 10→9 | tempo 0→3, regen 10→9 | 打满 30.0s · 对手剩 293.2 | true |
| close | 推荐（regen） | 28 / {  } | 2.7s 第3点 stage1 regen 10→9<br>5.4s 第6点 original regen 9→8 (no_split) | regen 10→8 | 你胜 25.2s · 对手剩 0 | false |
| close | regen（专拆） | 28 / {  } | 2.7s 第3点 stage1 regen 10→9<br>5.4s 第6点 original regen 9→8 (no_split) | regen 10→8 | 你胜 25.2s · 对手剩 0 | false |
| close | regen → tempo | 33 / {  } | 2.7s 第3点 stage1 regen 10→9<br>5.4s 第6点 replace tempo 0→3 | regen 10→9, tempo 0→3 | 打满 30.0s · 对手剩 18.5 | true |
| close | tempo（专拆） | 33 / {  } | 2.7s 第3点 stage1 tempo 0→3<br>5.4s 第6点 original tempo 3→7 (no_split) | tempo 0→7 | 打满 30.0s · 对手剩 21 | false |
| close | tempo → regen | 33 / {  } | 2.7s 第3点 stage1 tempo 0→3<br>5.4s 第6点 replace regen 10→9 | tempo 0→3, regen 10→9 | 打满 30.0s · 对手剩 17.2 | true |
| short | 推荐（regen） | 4 / {  } | 2.7s 第3点 stage1 regen 1→0 | regen 1→0 | 你胜 3.6s · 对手剩 0 | false |
| short | regen（专拆） | 4 / {  } | 2.7s 第3点 stage1 regen 1→0 | regen 1→0 | 你胜 3.6s · 对手剩 0 | false |
| short | regen → tempo | 4 / {  } | 2.7s 第3点 stage1 regen 1→0 | regen 1→0 | 你胜 3.6s · 对手剩 0 | false |
| short | tempo（专拆） | 4 / {  } | 2.7s 第3点 stage1 tempo 0→3 | tempo 0→3 | 你胜 3.6s · 对手剩 0 | false |
| short | tempo → regen | 4 / {  } | 2.7s 第3点 stage1 tempo 0→3 | tempo 0→3 | 你胜 3.6s · 对手剩 0 | false |
| tempo_only | 推荐（tempo） | 33 / {  } | 2.7s 第3点 stage1 tempo 0→3<br>5.4s 第6点 original tempo 3→7 (no_split) | tempo 0→7 | 打满 30.0s · 对手剩 36 | false |
| tempo_only | tempo（专拆） | 33 / {  } | 2.7s 第3点 stage1 tempo 0→3<br>5.4s 第6点 original tempo 3→7 (no_split) | tempo 0→7 | 打满 30.0s · 对手剩 36 | false |
| dummy | 推荐（exposed） | 33 / {  } | 2.7s 第3点 stage1 exposed 0→1<br>5.4s 第6点 original exposed 1→2 (no_split) | exposed 0→2 | 打满 30.0s · 对手剩 7.4 | false |

## A2 边界（构造，P07HuntSplit.judge / points）

| 边界 | 结果 |
| --- | --- |
| 两下恰好隔满间隔 | ["point", "point"] |
| 差一刻 | ["point", "gap"] |
| 主副相同 | plan same_target / false · 1.0s 第3点 stage1 armor 100→90<br>2.5s 第6点 original armor 90→80 (no_split) · 战后 armor 100→80 · 发现 false |
| 仅暴露 | plan primary_missing / false · 1.0s 第3点 stage1 exposed 0→1<br>2.5s 第6点 original exposed 1→2 (no_split) · 战后 exposed 0→2 · 发现 false |
| 副目标第二档前消失 | plan ok / true · 1.0s 第3点 stage1 armor 100→90<br>2.5s 第6点 original armor 90→80 (secondary_gone) · 战后 armor 100→80 · 发现 false |
| 当前甲已空（甲→恢复） | plan ok / true · 1.0s 第3点 stage1 armor 0→0<br>2.5s 第6点 replace regen 10→9 · 战后 armor 0→0, regen 10→9 · 发现 true |
| 当前甲已空（恢复→甲） | plan ok / true · 1.0s 第3点 stage1 regen 10→9<br>2.5s 第6点 replace armor 0→0 · 战后 regen 10→9, armor 0→0 · 发现 false |
| 点数涨到 24 | 档位 2 个 · armor 100→90, regen 10→9 |
| 同一串命中重放再进入 | 档位 2 个 · 重放部分 ["gap", "gap", "gap", "gap", "gap", "gap"] |
