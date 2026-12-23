# MAP-MAKER · 地图制作器与测试用固定地图

> **已接手 · Claude**　2026-12-23，线程「做地图制作器，手动摆放节点」，分支 `claude/project-thread-h0j8d1`。请勿另写实现，改动先找持有人。
>
> **已做完，等合并**：报告 [476](../../reports/476-map-maker.md)。

作者 2026-12-23 要求：引入地图制作器，能手动修改并放置节点，像教程那样的固定地图，不需要再随机生成。

## 文件范围

- `ui/map_editor/`、`ui/map/line_map_layout.gd`、`ui/map/map_layout.gd`、`ui/map/map_view.gd`（只加拖点）、`core/map/map_preset.gd`
- `core/enemies/enemy_placer.gd` 的 `fill()`、`place_one()`：固定地图点名的敌人不再被敌池重抽（和「查清代码复杂度和测试为何慢」线程说过）
- `tests/fixtures/maps/`（新），`tests/support.gd` 加取图入口
- 换成固定地图的测试：`test_hour_events`、`test_events_303`、`test_ruins_events`、`test_map03_ridge_enemies`、`test_p04_flow`

别的线这段时间仍可往这些测试里加用例；开局部分请沿用文件里的 `_at` / `_run_with`，我会换掉它们的内部。
