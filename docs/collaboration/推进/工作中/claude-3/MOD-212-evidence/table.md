# MOD-212 证据（代码 a1d46e864，基线 c986f411a）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_212`（隔离 HOME / XDG_DATA_HOME，内存里的局）→ 退出 0，通过 34 项断言。
邻近：`-- test_shop_barter_290 test_game_flow test_layering` → 退出 0，3 套件 413 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过。

| 场景（free_mode 种子 7，同种子两局：一局调原版、一局走候选） | 候选 | 原版对照 |
|---|---|---|
| 半揭示搜索后战败 | 顺序 unseen_recorded → search_closed → phase；亮过的落地、没亮过的算没搜到 | 地面、阶段、原因相同 |
| 重复结束 | already_over，地面与原因不变 | 原版 fail 返回 false |
| 双向摆货后撤离 | 我的货回棋盘、商人的货回店；shop_closed 在阶段之前 | 棋盘、地面、钱包、阶段相同 |
| 无会话、有待战与未决选项，战败 | 清掉待战与未决选项；只记阶段 | 相同 |
| 首领没倒 / 倒了 | boss_not_cleared / 直撤 reason=boss，不付费 | 相同 |
| 读回已结束的局再结束 | already_over，不补发收获 | 相同 |
| 报告关 / 坏值 | 只去报告；顺序与地面一样 | 原版无开关 |

未测：结算屏界面（归一线）；普通取件、离点存放、撤离收费（卡内排除）。
