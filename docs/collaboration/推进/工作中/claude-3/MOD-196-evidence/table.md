# MOD-196 证据（代码 505cedb11，基线 c986f411a）

命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_196`（隔离 HOME / XDG_DATA_HOME）→ 退出 0，通过 44 项断言（「读不出」用例里引擎打的 Parse JSON failed 是预期）。
邻近：`-- test_level_372 test_meta_progression_319c test_layering` → 退出 0，3 套件 354 项通过。
警告探针：只见探针自身 INTEGER_DIVISION 一条，本卡新增 0。字符集检查通过。
真旧档：tests/fixtures/saves/2026-12-13-p00-returned/meta.json 复制到 user:// 读出（迁移到当前版本）后塞进旧科技；复制件和迁移备份用完即删。

| 场景 | 计划（候选） | 读出的局外 |
|---|---|---|
| 重选 3 级 + 精英 1 + 首领 1 + 现役 1 + 未知 2，见识 5 / 已用 20，重选投料 wood×2 | 返还 11，已用 20 → 9（扣 11），见识 5 → 16；投料单列；现役、未知只列出 | 与原版 from_dict 逐项一致（to_dict 全文相同） |
| 关提示 / 带上研究、效果关闭键 / 坏值 | 提示为空或停，退还照样 16 | 同 |
| 重选 7 级（越界） | 压到 3 级，退 6，标 over | 同原版 |
| 零级 / 负数 | 退 0，照删 | 同原版 |
| 见识 1 / 已用 4，退 6 | 已用扣到 0，差 2 单列，见识 7 | 同原版 |
| 新版本 / 旧版本未迁移 / 读不出 | readonly / version / bad，不出计划；提交新版本档文件原样 | — |
| 存盘失败 | save_failed，原文件不动 | — |
| 提交成功后拿旧计划再提交 | changed | — |
| 两次重启 | 计划为空、提交 nothing；见识收支同第一次，不累计 | — |
| 新档 | 没有可退的 | — |

未测：读档时的宿主接线（原版在 from_dict 里直接退，候选需由一线在 MetaSave.read 前调 plan / commit）。
