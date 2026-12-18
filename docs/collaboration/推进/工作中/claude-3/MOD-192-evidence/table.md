# MOD-192 证据（代码 688ba0454，基线 c26bccbeb）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_192`（隔离 HOME / XDG_DATA_HOME，存档位根目录 user://test_mod192_*_slots）→ 退出 0，通过 37 项断言（坏目标用例读坏 JSON 时引擎打的 Parse JSON failed 是预期）。
邻近：`-- test_save_interrupt_1202 test_flow_wiring test_author_087 test_layering` → 退出 0，4 套件 3738 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过。

| 场景 | 候选 | 原版对照 |
|---|---|---|
| 两档（第 1 位 7 局 + 进行中一局，第 2 位 3 局）正常切 | 原档写成，切到第 2 位；第 2 位局外文件 md5 不变；第 1 位那一局留在磁盘 | load_slot 同 |
| 同一位再读 | same_slot，不重开、不丢这一局 | 原版会存局外、重开、清掉内存里的这一局 |
| 原档写错（注入） | 不切，当前位 / 这一局 / 局外原样，两档 md5 不变；再试成功 | — |
| 原档真写不进（局外路径指到目录） | 不切，留在第 1 位 | 原版 load_slot 照切并返回 true，第 1 位那次改动丢了不报 |
| 开关关 / 坏值 | 照原版切，但 source = write_failed 照实报 | — |
| 目标 0 / 4 | invalid，没写原档 | — |
| 读空位 | empty，没写原档、没切 | 原版也 false |
| 坏目标（局外读不出） | 只读查询 bad，不备份；打开时备份在目标位自己的目录，第 1 位不被覆盖 | use_slot 同 |
| 原档只读（更新版本） | readonly，不写，照切 | 原版 save_meta 不写 |
| 连续两次重启 | 设置记着第 2 位，两档 md5 不变；切回第 1 位那一局接着玩 | — |

未测：读取存档屏、删除流程（卡内说不改正式切档与删除）；修复报告展示不重做（本模块不碰 repair_path）。
