# MOD-202 证据（代码 727ff814b，基线 c986f411a）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_202`（隔离 HOME / XDG_DATA_HOME，档位在 user://test_mod202_*）→ 退出 0，通过 47 项断言。
邻近：`-- test_unified_tutorial_a test_p00_baseline test_tutorial2 test_layering` → 退出 0，4 套件 410 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过。

| 场景 | 候选 | 原版对照 |
|---|---|---|
| 新档 | 只列 prologue（tutorial），其余 tutorial_first | 同列表 |
| 第一段通了 | 卡在 prologue_2 | 同列表 |
| 教程通完、主图没开 | 只列 free_mode（permanent）；教程 cleared，钟楼 main_closed | 同列表 |
| 主图开了 | free_mode、clockwork_hourglass 按 order | 同列表 |
| 全部解锁开 | 钟楼 temporary，不写永久开图；凭据变 | 同列表 |
| 全部解锁关回 | 列表与凭据回原样；开着时的凭据确认 changed | 原版按下标 |
| 一章都没解锁 | 兜底 fallback，主图仍按开图条件 | 同列表 |
| 切片同序号 0 | 顺序同原版；pick_last 取后一个 | 同原版 _restore_last |
| 老切片档 | 不卡教程，同列表 | 同列表 |
| 换档 / 解锁变化 / 未知章 | changed / changed / unknown；切回原档原凭据又对得上 | 原版下标可能落到别章 |
| 说明关 / 坏值 | 只去原因；准入、凭据、确认结果不变（关着拦 closed） | 原版无开关 |
| 两轮读回 | 同列表同凭据，局外字节不变 | — |

未测：开局屏界面与原因文字（归一线）；章节数据本身（卡内不改）。
