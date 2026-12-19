# MOD-188 证据（代码 1fc8394b6，基线 c26bccbeb）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_188`（隔离 HOME / XDG_DATA_HOME）→ 退出 0，通过 81 项断言。
邻近：`-- test_barks_423 test_layering test_staff_cycle_175` → 退出 0，3 套件 2283 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查：新增文件无字表外字。

| 场景 | 候选 | 原版对照 |
|---|---|---|
| 真战果（法杖淬裂）交原版 battle_finished × 猎手 hunter_1 / BOSS core_guardian / 普通 raider / 没台词文件 × 胜 / 负 | 说话者、战前记忆副本、中段句数、写后记忆全同 | payload speaker / bark_memory / bark_mid，meta.bark_memory |
| 候选调用前后战斗随机数 | 不变 | — |
| 连续胜负 | 第 2 场读第 1 场写下的；本场输入是战前副本，写完不变 | 原规则 |
| 同一结果重发 | again，不写 | 原版每发一次写一次 |
| 旧场回看（更早 order） | stale，不覆盖新记忆 | 原版无凭据 |
| 不同说话者 | 顺序各算各的，互不影响 | — |
| 没台词文件 / 普通、精英 | 没人说不记 / 照说不记（no_memory_source） | 原规则 |
| 关对白 | 不说、中段 0，记忆照写 | 原版无开关 |
| 关记忆 | 照说、本场不读旧记忆、不写不清旧档 | — |
| 坏值 / 交叉关闭 | 只停那一项 / 不说不读不写 | — |
| 切档 + 存读两轮 | 顺序与去重按档分开；读回后下一场读上次有效记忆 | — |

未测：凭据 order 由宿主给（MOD-186 场次号接入后一线定），本卡只用注入值；回放屏台词实际显示（界面归一线，test_barks_423 已覆盖）。
