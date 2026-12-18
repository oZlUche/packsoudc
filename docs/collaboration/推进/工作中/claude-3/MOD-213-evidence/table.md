# MOD-213 证据（代码 f65aeec63，基线 c986f411a）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_213`（隔离 HOME / XDG_DATA_HOME，内存里的局）→ 退出 0，通过 23 项断言。
邻近：`-- test_ten_ascensions_320 test_fusion_lore_305 test_layering` → 退出 0，3 套件 244 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过。

| 场景（free_mode 种子 7，战袋开局的真棋盘与地面） | 候选 | 原版对照 |
|---|---|---|
| 棋盘上两把同名刀，销毁一把 | 移除并通知一次；另一把不动；局档只有棋盘变 | 同 |
| 地上一件 | 移除并通知一次 | 同 |
| 已挪到地上，拿棋盘的旧请求 | moved，不动件，0 次通知 | 原版 remove 返回 null，false |
| 异局同号 | other_instance，两边件都在 | 原版会删掉别局的同号件 |
| 别局容器 | not_this_run | — |
| 读回后用旧实例重放 | other_instance，件还在 | 原版删掉读回后的同号件（宿主发现） |
| 未知原因 / 空件 | reason_unknown / no_item | — |
| 回调里重入 | 外层一次通知；内层 missing | 原版内层 remove 返回 null |
| 没有订阅者 | 照样移除 | 同 |
| 换位、丢下、捡起 | moved / dropped / picked，不算销毁 | — |
| 记录关 / 坏值 | 只去记录，订阅照收一次 | 原版无开关 |

未测：侵蚀概率、耐久、碎片掉落（卡内不改）；界面提示（归一线）。
