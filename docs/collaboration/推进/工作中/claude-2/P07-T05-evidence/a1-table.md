# P07-T05 A1 对照表（`8b4a38478`，`godot --headless --path . --script res://tools/p07/p07_trial_skill.gd -- --table`，退出码 0）


## 起点（来自 L2-06 演练样本）

| 样本 | 演练样本 | 匕首 knife | 淬火匕首 third | 制式短剑 sword | 耐力回复/秒 | 时长 | 未选的也带上 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| rack | a1_five | 耗 2 · 1.0 秒就绪 | 耗 3 · 1.0 秒就绪 | 耗 5 · 1.0 秒就绪 | 0 | 1.5 | 否 |
| late | a2_step | 耗 2 · 1.0 秒就绪 | 耗 3 · 1.0 秒就绪 | 耗 5 · 1.0001 秒就绪 | 0 | 1.5 | 否 |
| crowd | a2_third | 耗 2 · 1.0 秒就绪 | 耗 3 · 1.0 秒就绪 | 耗 5 · 1.0 秒就绪 | 0 | 1.5 | 是 |
| again | a2_second | 耗 2 · 1.0 秒就绪 | 耗 3 · 1.0 秒就绪 | 耗 5 · 1.0 秒就绪 | 5 | 2.5 | 否 |

## 每种选法（行 = 先手 → 接手，列 = 起始耐力；格 = 达标或原判定原因）

### rack

| 先 → 后 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| knife → third | short_yielder | short_receiver | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford | both_afford | both_afford |
| knife → sword | short_yielder | short_receiver | short_receiver | short_receiver | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford |
| third → knife | short_yielder | short_yielder | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford | both_afford | both_afford |
| third → sword | short_yielder | short_yielder | short_receiver | short_receiver | **达标** 1.00 | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford |
| sword → knife | short_yielder | short_yielder | short_yielder | short_yielder | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford |
| sword → third | short_yielder | short_yielder | short_yielder | short_yielder | **达标** 1.00 | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford |

### late

| 先 → 后 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| knife → third | short_yielder | short_receiver | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford | both_afford | both_afford |
| knife → sword | not_together | not_together | not_together | not_together | not_together | not_together | not_together | not_together | not_together |
| third → knife | short_yielder | short_yielder | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford | both_afford | both_afford |
| third → sword | not_together | not_together | not_together | not_together | not_together | not_together | not_together | not_together | not_together |
| sword → knife | not_together | not_together | not_together | not_together | not_together | not_together | not_together | not_together | not_together |
| sword → third | not_together | not_together | not_together | not_together | not_together | not_together | not_together | not_together | not_together |

### crowd

| 先 → 后 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| knife → third | third | third | third | third | third | third | third | third | third |
| knife → sword | third | third | third | third | third | third | third | third | third |
| third → knife | third | third | third | third | third | third | third | third | third |
| third → sword | third | third | third | third | third | third | third | third | third |
| sword → knife | third | third | third | third | third | third | third | third | third |
| sword → third | third | third | third | third | third | third | third | third | third |

### again

| 先 → 后 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| knife → third | short_yielder | short_receiver | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford | both_afford | both_afford |
| knife → sword | short_yielder | short_receiver | short_receiver | short_receiver | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford |
| third → knife | short_yielder | short_yielder | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford | both_afford | both_afford |
| third → sword | short_yielder | short_yielder | short_receiver | short_receiver | **达标** 1.00 | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford |
| sword → knife | short_yielder | short_yielder | short_yielder | short_yielder | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford | both_afford |
| sword → third | short_yielder | short_yielder | short_yielder | short_yielder | **达标** 1.00 | **达标** 1.00 | **达标** 1.00 | both_afford | both_afford |

## 逐条（原样 / 所选；同一初态、同一种子 20261216）

| 样本 | 先 → 后 · 耐力 | 判定时刻 | 原样（调度顺序） | 所选（调度顺序） | 剩耐力 | 连击 | 断连（次/清层） | 这一刻出手数 | 让出的一击 | 其余同刻未让 | 结论 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| rack | knife → sword · 5 | 1.00 | knife 付2 下次 2.00 → sword 缺耐 下次 1.99 | knife 让出 下次 2.00 → sword 付5 下次 2.00 | 3 / 0 | 0 / 1 | 1/1 · 0/0 | 1 / 1 | 4 | — | 达标 |
| rack | knife → sword · 7 | 1.00 | knife 付2 下次 2.00 → sword 付5 下次 1.99 | knife 付2 下次 2.00 → sword 付5 下次 1.99 | 0 / 0 | 2 / 2 | 0/0 · 0/0 | 2 / 2 | 0 | — | both_afford |
| rack | knife → sword · 3 | 1.00 | knife 付2 下次 2.00 → sword 缺耐 下次 1.99 | knife 付2 下次 2.00 → sword 缺耐 下次 1.99 | 1 / 1 | 0 / 0 | 1/1 · 1/1 | 1 / 1 | 0 | — | short_receiver |
| rack | knife → sword · 1 | 1.00 | knife 缺耐 下次 2.00 → sword 缺耐 下次 2.00 | knife 缺耐 下次 2.00 → sword 缺耐 下次 2.00 | 1 / 1 | 0 / 0 | 0/0 · 0/0 | 0 / 0 | 0 | — | short_yielder |
| rack | sword → knife · 5 | 1.00 | sword 付5 下次 2.00 → knife 缺耐 下次 1.99 | sword 让出 下次 2.00 → knife 付2 下次 2.00 | 0 / 3 | 0 / 1 | 1/1 · 0/0 | 1 / 1 | 8 | — | 达标 |
| rack | knife → third · 3 | 1.00 | knife 付2 下次 2.00 → third 缺耐 下次 1.99 | knife 让出 下次 2.00 → third 付3 下次 2.00 | 1 / 0 | 0 / 1 | 1/1 · 0/0 | 1 / 1 | 4 | — | 达标 |
| rack | third → sword · 7 | 1.00 | third 付3 下次 2.00 → sword 缺耐 下次 1.99 | third 让出 下次 2.00 → sword 付5 下次 2.00 | 4 / 2 | 0 / 1 | 1/1 · 0/0 | 1 / 1 | 7 | — | 达标 |
| late | knife → sword · 5 | —（先 1.0000 秒、后 1.0001 秒） | — | — | — | — | — | — | — | — | not_together |
| late | knife → third · 3 | 1.00 | knife 付2 下次 2.00 → third 缺耐 下次 1.99 | knife 让出 下次 2.00 → third 付3 下次 2.00 | 1 / 0 | 0 / 1 | 1/1 · 0/0 | 1 / 1 | 4 | — | 达标 |
| crowd | knife → sword · 5 | 1.00 | knife 付2 下次 2.00 → sword 缺耐 下次 1.99 → third 付3 下次 2.00 | knife 付2 下次 2.00 → sword 缺耐 下次 1.99 → third 付3 下次 2.00 | 0 / 0 | 1 / 1 | 1/1 · 1/1 | 2 / 2 | 0 | — | third |
| again | knife → sword · 5 | 1.00 | knife 付2 下次 2.00 → sword 缺耐 下次 1.99 | knife 让出 下次 2.00 → sword 付5 下次 2.00 | 3 / 0 | 0 / 1 | 1/1 · 0/0 | 1 / 1 | 4 | 2.00 秒 used | 达标 |
| again | knife → sword · 7 | 1.00 | knife 付2 下次 2.00 → sword 付5 下次 1.99 | knife 付2 下次 2.00 → sword 付5 下次 1.99 | 0 / 0 | 2 / 2 | 0/0 · 0/0 | 2 / 2 | 0 | — | both_afford |

判定只读两场自己的出手行、连击账与让手行：原样里接手的那件在这一刻缺耐且断连，所选里先手让出（照常进冷却、不付、不出手），接手的那件自己付费出手、这一刻不断连、出手数不多于原样。
TABLE OK · A1 4 rows · 0 mismatches
