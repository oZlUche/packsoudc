# MOD-72 · 阵型背包预设与换件失效 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-72](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m72) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 3c226f74 |
| 认领时间 | 2026-12-18 00:23 UTC |
| 基线 | `48787e4801b300b70d2c186e9a6b13eb026baab6`（#1849，MOD-23） |
| 分支 | `collab/mod-72-formation-preset-r1` → `collab/mod-23-formation-r1` |

## 写入范围

本记录与同级 `MOD-72-evidence/`；新增 `core/run/mod_72/`、`tests/**/test_mod_72_*`、`tools/mod_72_*` 及对应 UID。MOD-23 实现、L2-09 阵型演练、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：独立的背包预设读写与有效性查询（角色、趟、布局修订、目标 UID、槽位）；plan 与自动开场共用同一份有效预设；失效只停依赖目标的效果，回背包才允许改，不自动改绑同名件。a2_gear 与多格盾样例：旋转、卸下、同名换件、旧档缺字段、双读回；恢复资格不凭空多装；plan / play 对照 5 秒与 6 秒边界、主动目标失效时被动仍生效、开战后改配置只影响下场。

## 交件（2026-12-18）

- 可测提交：`dcf477506`（基线 MOD-23 `48787e480`；之后只加本记录与证据）。提交：认领 `57da89f2e` → A1 核心与测试 `ff179f0c3` → 工具与警告清零 `dcf477506`
- 新增：`core/run/mod_72/` —— `Mod72Keys`（一键 `formation.preset` = 出战目标从背包预设来；八张牌各自的开关仍归 MOD-23）、`Mod72Config`（坏值只停本项 invalid、原演练不在 = absent、未知键留；`layout.*` / `order.*` 原样交 `Mod23Config`）、`Mod72Bag`（这一趟背包：件与位置取原演练布局，本层只多记卸下、同名换件（新实例新 UID）、修订号 rev、趟号 trip；改动 move / turn / unequip / equip / swap，装回只能装回卸下的那件）、`Mod72Preset`（预设 = 角色、趟、修订、每槽 s1..s4 的目标 UID + 存时件名、位置、朝向；`check` 只读有效性：整份 old_save / other_char / other_trip / none，单槽 gone / replaced / moved；`picks_of` 只把有效槽交给原演练，其余清空）、`Mod72Flow`（背包 ↔ 开打：只有在背包才能写预设、改背包；`start` 一次冻结 MOD-23 关闭项与同一份目标，开场计划与自动开场都读这份）、`Mod72Run`（存读 + `HOST_POINTS`，战中可存读接着打）；测试 `tests/run/test_mod_72_preset.gd`（50 项）；工具 `tools/mod_72_preset.gd`；证据 [table.md](MOD-72-evidence/table.md)
- L2-09 演练、阵型规则、MOD-23 实现一行没改

### A1（亲测，a2_gear：持 02S1 / 02S3 / 02S4，剑斧为目标；全开）

| 背包 | 件数 | 槽位 | 开场目标 s1 / s3 / s4 | 齐步 / 延后 / 接力 |
|---|---|---|---|---|
| 不动 | 4 | 全有效 | 剑+斧 / 斧 / 斧→剑 | 2 / 1 / 0 |
| 卸斧 | 3 | 三槽 gone | 全空 | 0 / 0 / 0 |
| 卸斧后装回同一把 | 4（不多一件） | 全有效 | 同不动 | 2 / 1 / 0 |
| 同名换斧 | 4 | 三槽 replaced | 全空（不改绑新斧） | 0 / 0 / 0 |
| 换趟 / 旧档缺字段 | 4 | other_trip / old_save | 全空 | 0 / 0 / 0 |

- 不动那场与原演练「同件同目标、不卸下」逐事件相同；背包预览、开场计划、实打计划的目标 UID 三处相同
- 对照原演练 a2_gear（先选后卸斧）：计划仍指着已卸的斧，三张牌都打不出；本层在背包里就报 gone
- 关 `formation.preset` = 原演练：同名换斧、换趟、旧档都按件名把新斧当目标（这正是卡要堵的自动改绑）
- 再装回 → already，原布局没有的件 → unknown：恢复资格不会凭空多装一件；重选新斧只能回背包明确写预设
- 多格盾（鸢盾 2×3，a1_hold 持 02S2 + 02P2）：转一下 → s2 moved，守线停、盾阵照算；转回原朝向 → 恢复有效（修订号已变，另报 rev_same = false）；放不下的挪位 blocked 不动

### 5 秒 / 6 秒边界（a2_edges，持 02P2、02P4、02S1、02S4）

- 换剑后 s1 / s4 replaced：齐步、接力不出，整场与只持两张被动的原演练逐事件相同
- 两种情形同样：4.9 秒那击格挡 11（盾阵内），5.0 秒那击格挡 9（盾阵止）；掩护最后一次 5.4 秒，6 秒起不再加

### 开打冻结、存读

- 战中写预设、改背包、再开打都拒（not_in_bag）；这一场照开打时冻结的开关与目标打，结果与没改时逐事件相同；下一场关齐步才生效
- 背包中、战中各 JSON 往返两次：开关、有效性、件与 UID 相同；战中读回照冻结打，逐事件相同；旧档无 mod72 = 全开、无预设

### 阻断调用点

- 原演练 play / plan_of 的目标是布局件名、每场重建棋盘：宿主要按本趟背包的 UID 交目标（`Mod72Flow.BLOCKED`、`Mod72Run.HOST_POINTS`）；本层只把有效槽的件名交过去

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_72`（`dcf477506`） | 通过 50 项 | 0 |
| 同上 `-- test_mod_23` / `-- test_p07_marcus_formation` | 通过 356 项 / 1402 项、3 个套件 | 0 / 0 |
| `godot --headless --path . --script res://tools/mod_72_preset.gd` | 三种开关 × 六种背包 + 原演练对照 + 多格盾 + 5 / 6 秒边界 | 0 |
| `WARN_PORT=6073 bash tools/warnings.sh` | 只有基线 3 条 `bake.gd`，本卡 0 | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 快速层：待补记 | — |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；背包界面与开打接线归一线；原演练 UID 是演练号，同名新件的 UID 由本层另编（原件 + 换过次数 × 100000）

### 想请 Codex 定的四点

1. 目标挪位或旋转（同一件、UID 不变）也算失效（moved），要回背包确认；转回原位置朝向即恢复 —— 照这样？还是同一件只要还在就保留？
2. 换趟整份失效（other_trip），不带到下一趟 —— 照这样？
3. 旧档缺字段整份停（old_save），不回退到按件名取目标 —— 照这样？
4. 关 `formation.preset` 完全回原演练（按件名取目标，会自动当同名新件为目标）—— 照这样？

### 余量

本卡交出后，已发布、可按序接续的是 MOD-76 → 79 → 82（main db1957453 发布表），待接 **3**。下一张 MOD-76。
