# MOD-205 证据（代码 756bccb5c，基线 c986f411a）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_205`（隔离 HOME / XDG_DATA_HOME，内存里的局）→ 退出 0，通过 28 项断言。
邻近：`-- test_game_flow test_score_269 test_layering` → 退出 0，3 套件 324 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过。

| 场景（free_mode 种子 7，原版入口 _open_search / open_dig） | 候选 | 原版对照 |
|---|---|---|
| A 首次开即退 | would_count new；计 1，点上实际 0 下 | tally 1 |
| A 再开 / 会话开着再开（遇敌后接着搜同理） | already，不加 | tally 不加 |
| 异点 B | 2，集合与计数 ok | tally 2；计分输入 RunResult.estimate().searches 相同 |
| 资源点 | 照常计 1，明细标 resource | 相同 |
| 独立发掘 | detached，不加；之后正常开才 +1 | 相同 |
| 同种子两局，一局每步查询 | 搜出的东西、计数相同；查询前后局档逐字节相同 | — |
| 两次存读 | 集合与计数不变，翻过的仍 already | 相同 |
| 新局同号点 | new，不串 | — |
| 旧档缺 searched_nodes | missing_set，原样报 tally，不猜 | 原版读成空集合（同点会再计一次） |
| 集合与计数对不上 | mismatch | — |
| 明细关 / 坏值 | 只去明细 | 原版无开关 |

未测：账单界面（归一线）；宝箱是否算搜点（宿主发现，待定）。
