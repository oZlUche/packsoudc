# MOD-451 并列出手父链对照

己方 A=11、B=12 开战出手，C=13、D=14 每 1 秒自主出手；对手 F=21 受伤前同步出手、每 1.5 秒打回来；己方每秒回 2 点生命。主人 −2 = 回复。

| 序号 | 时刻 | 事件 | 按载荷认的主人 | 链上出手 | 独立父链 | 根 | 根事件 | parent_chain 一致 | 认主 |
|---:|---:|---|---:|---|---|---:|---|---|---|
| 5 | 0.0 | status_stacked | 21 | [21] | [5, 4, 3] | 3 | before_damage | 是 | 对 |
| 8 | 0.0 | damage | 11 | [11] | [8, 1, 0] | 0 | battle_start | 是 | 对 |
| 9 | 0.0 | status_stacked | 11 | [11] | [9, 1, 0] | 0 | battle_start | 是 | 对 |
| 14 | 0.0 | status_stacked | 21 | [21] | [14, 13, 12] | 12 | before_damage | 是 | 对 |
| 17 | 0.0 | damage | 11 | [11] | [17, 1, 0] | 0 | battle_start | 是 | 对 |
| 22 | 0.0 | status_stacked | 21 | [21] | [22, 21, 20] | 20 | before_damage | 是 | 对 |
| 25 | 0.0 | damage | 12 | [12] | [25, 18, 0] | 0 | battle_start | 是 | 对 |
| 26 | 0.0 | status_stacked | 12 | [12] | [26, 18, 0] | 0 | battle_start | 是 | 对 |
| 32 | 1.0 | status_stacked | 21 | [21] | [32, 31, 30] | 30 | before_damage | 是 | 对 |
| 35 | 1.0 | damage | 13 | [13] | [35, 28] | 28 | item_fired | 是 | 对 |
| 36 | 1.0 | status_stacked | 13 | [13] | [36, 28] | 28 | item_fired | 是 | 对 |
| 42 | 1.0 | status_stacked | 21 | [21] | [42, 41, 40] | 40 | before_damage | 是 | 对 |
| 45 | 1.0 | damage | 14 | [14] | [45, 38] | 38 | item_fired | 是 | 对 |
| 46 | 1.0 | status_stacked | 14 | [14] | [46, 38] | 38 | item_fired | 是 | 对 |
| 52 | 1.5 | damage | 21 | [21] | [52, 48] | 48 | item_fired | 是 | 对 |
| 53 | 2.0 | resource_changed | -2 | [] | [53] | 53 | （无元数据） | 是 | 对 |
| 58 | 2.0 | status_stacked | 21 | [21] | [58, 57, 56] | 56 | before_damage | 是 | 对 |
| 61 | 2.0 | damage | 13 | [13] | [61, 54] | 54 | item_fired | 是 | 对 |
| 62 | 2.0 | status_stacked | 13 | [13] | [62, 54] | 54 | item_fired | 是 | 对 |
| 68 | 2.0 | status_stacked | 21 | [21] | [68, 67, 66] | 66 | before_damage | 是 | 对 |
| 71 | 2.0 | damage | 14 | [14] | [71, 64] | 64 | item_fired | 是 | 对 |
| 72 | 2.0 | status_stacked | 14 | [14] | [72, 64] | 64 | item_fired | 是 | 对 |

## 嵌套与缺项

- 嵌套后外层：A 两下伤害 [8, 17] 之间夹了 1 次对手出手，两下的父都是 [1, 1]。
- 对手受伤前出手的根是「受伤前」那一条自己（父 −1），没有接回正在结算的外层出手。
- 去掉 A 出手（1）的元数据：第 8 条走到 [8, 1] 就停，parent_chain 名字 ["damage", ""]，root_of 仍是 0。
- 去掉第 8 条自己的元数据：父链 [8]、根 8（不按同刻配给别的件）。
- 负序号：parent_chain(−1) = []，root_of(−1) = -1、root_of(−7) = -7。
- 追踪明细关 / 开：事件序号 [75, 75]、日志 [46, 46] 条、日志一致 true、元数据一致 true、开的那场明细 115 条。

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对照 一致
