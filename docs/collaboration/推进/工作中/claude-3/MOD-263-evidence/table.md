# MOD-263 证据表（真实武器实例，UID 41，本金 9）

| 场景 | structure | 原因 / 状态 | 原版读回 |
|---|---|---|---|
| 正常（JSON 数字） | ok | problems 空；固定词条 active | 词条照留、取整 |
| 改表（固定值 +3） | ok | 旧值保留，active；problems 1 条不符 | 旧值照留、取整 |
| 未知版本 v=9 | broken | 规则版本 9 不认识；告警 | 拿掉词条，UID 41、本金 9 照留 |
| 空 ID | broken | 条目缺 id 或值；告警 | 同上 |
| 非法值 "3" | broken | 条目缺 id 或值；告警 | 同上 |
| 缺列表 | broken | 缺词条列表；告警 | 同上 |
| 不是表 | broken | 词条不是表；告警 | 同上 |
| 值 0 / id mystery | ok | non_positive / unknown_id | 照留，不参与编译 |
| 没有词条 | absent | — | — |
| 两轮读回 | — | — | UID、词条、其余状态一致；随机流、局内号不动 |

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_263_affix`，32 项全过，退出码 0。
