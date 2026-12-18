# MOD-204 证据（代码 37a8424e2，基线 c986f411a）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_204`（隔离 HOME / XDG_DATA_HOME，写盘只用 user://test_mod204_meta.json）→ 退出 0，通过 32 项断言。
邻近：`-- test_score_269 test_meta_progression_319 test_layering` → 退出 0，共 277 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过。

| 场景 | 候选 | 原版对照（同一份结果交真 absorb） |
|---|---|---|
| 零分 | 不发见识、不记最佳 | 积分、局序、见识、最佳、记录逐项相同 |
| 每档前一分 / 正好那一分 | 见识 = insight_for | 整串逐项相同 |
| 旧最佳只记价值，同分 | 不换 | 相同 |
| 高一分 | 换成新的（记分） | 相同 |
| 撤离与先前战败同分 | 先来的留着 | 相同 |
| 禁发见识 | 分照加，见识 0 | 相同 |
| 同局重报 | duplicate，什么也不发 | 原版也不发 |
| 没 run_id 的同一份预览再交 | changed，不二次加分 | 原版会再加一次（宿主发现） |
| 写失败 | save_failed，整段退回；同一份预览重试写成，只加一次 | 重试后与原版一次 absorb 相同 |
| 两轮重启 | 积分、见识、局序、最佳读回一样；再报 duplicate | — |
| 提示关 / 坏值 | 只去提示，入账一样 | 原版无开关 |

未测：结算屏提示界面（归一线）；absorb 里物品、资金、图鉴部分（卡内不动）。
