# MOD-194 证据（代码 2dfc336af，基线 c26bccbeb）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_194`（隔离 HOME / XDG_DATA_HOME）→ 退出 0，通过 38 项断言。
邻近：`-- test_ten_ascensions_320 test_layering` → 退出 0，2 套件 189 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过。
真旧档：tests/fixtures/saves/2026-12-13-p00-returned/meta.json，先复制到 user:// 临时路径再读（直接读会在仓库里留下 meta.json.v9.bak 迁移备份）。

| 场景 | 候选 | 原版对照 |
|---|---|---|
| 真旧档原样（只在普通难度撤离过） | 没有可补的 | — |
| 仅 best_run 有据（进阶三撤离） | 补 ascension_4，出处 best_run；预览不写；授予与解锁表、可选顺序同原版 | backfill_difficulty_unlocks / available_difficulties |
| 重复提交 | 不再授予 | 原版幂等 |
| 重复撤离（历史两行 + 最佳一局） | 一个键，出处 history + best_run | 同 |
| 战败（进阶六） | 不补 | 同 |
| 未知难度（ascension_99） | 只列进 unknown，不补 | 原版静默跳过 |
| 两档同一个解锁键 | 只补一次 | 同 |
| 首胜地图 main: 键 | 不变 | — |
| 只读档（更新版本） | 不授予，给计划 | 原版在内存里授予（存不下去） |
| 写失败 | 撤回这次新加的键 | 原版不撤回 |
| 写失败后两轮重启（MetaSave 存读） | 第一轮补上、第二轮不再补，共授予一次 | — |
| 关提示 / 坏值 | 照补，提示清单空，原因 off / bad_value | — |
| 临时全解锁 | 永久可选不变，多出临时可选；不写局外；全解锁时提交也不写临时那份；关掉后临时那份消失 | — |

未测：成就开关关闭时的宿主路径（原版 check_achievements 在成就关时也照补，本模块不读成就开关）；开局屏的实际列表（界面归一线）。
