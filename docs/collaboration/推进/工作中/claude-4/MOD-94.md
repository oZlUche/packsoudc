# MOD-94 · 关借包后直接摆放自有装备 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-94](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m94) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 16172866 |
| 认领时间 | 2026-12-18 01:20 UTC |
| 基线 | `fa877fa0410b4aab489f136ab8e477dca6beb8a8`（#1860，MOD-32） |
| 分支 | `collab/mod-94-own-layout-r1` → `collab/mod-32-loan-layout-r1` |

## 写入范围

本记录与同级 `MOD-94-evidence/`；新增 `core/run/mod_94/`、`tests/**/test_mod_94_*`、`tools/mod_94_*` 及对应 UID。MOD-32 实现、借包原服务、物品库、占位规则、存档、注册表、界面与双语只读；MOD-27 宿主不写，公共入口与正式接线交一线。

## 下一交件点

A1：不产生临时借物的空布局初始化，按自有 UID 与位置直接摆放（原物品库与占位规则）；借包、推荐初摆可分别关，旧借物照原规则归还。核空仓、自有同名不同件、满格、占位冲突、重复放入、失败重试，逐步对仓库、背包与出发清单；禁借时借物构造调用为零，拒绝不消耗 UID，存读后原物守恒，正常借包与离场归还照旧。

## 交件（2026-12-18）

代码与测试 `e2b422bfe`；证据 [MOD-94-evidence/table.md](MOD-94-evidence/table.md)（`tools/mod_94_layout.gd` 输出）。MOD-32 实现、L2-18 原服务一行没改；MOD-27 宿主未写。

### A1（亲测：L2-18 布局副本与账户模拟，MOD-32 之上）

- 新键 `loan.plan`（推荐初摆，默认开，坏值只停本项）；`loan.new` / `loan.restore` 原样交 MOD-32；存档键 `mod94` = 开关 + 回执
- 开页 `Mod94Layout.open`：全开 = 原 open 一字不差；推荐初摆关 = 借包照借但都在卸下栏，可按原 put_back 放回，不放回的出发时当场归还；新借关 = 空布局，**不调原 fresh，借件构造 0 次**，固定物 UID 与下一个号与原样相同（三角色 × 四种开关都核过）
- 直接摆 `Mod94Layout.place(acc, db, book, uid, at, rot, {rid})`：货架上的自有包按位置上板（原手查 + 真实棋盘），仓库副本里的自有物按位置进包（原 add_kit，带原 UID）；占推荐位之后的空字母位名
- 拒绝不动副本、不取号（账户号、副本号逐步不变）；同号重发 = 原回执；已摆过 = placed；不是自有物 = no_thing
- 出发 / 撤离交 MOD-32 与原服务：新借关时借出记录 loans [] / left []，货架、仓库按原规则搬空，撤离后自有包回货架、自有物回仓库

### 对照（证据表 + 测试）

- 空仓：新存档无货架包、无仓库物，开页空板；无包时自有物放不下，空背包也能出发
- 同名不同件：三只 bag_leather（两只老档首赠、一只买的）各自 UID 上板
- 占位冲突：第二只压住第一只 = overlap；同格再放 = cant_place；出界 = out（板上没有空位时同样这三种拒法）
- 重复放入：placed；失败重试：换位后成，同号重发原回执
- 旧借物：第 1 趟借着出发，路上开页原规则拒，撤离三只借包照原规则收回；第 2 趟新借关开页不借
- 两轮存读：摆到一半存读一字不差，读回后接着摆、出发、撤离与不存档相同；每件自有物各在一处（守恒）；旧档无 `mod94` = 全开

### 阻断调用点

- 原 `P07LoanLayoutTrip.open` 总调 `fresh` 造三只借包；原 `carry` 只放第一个空位、自有包只能 swap_own 换借包：本层自建空副本、自做按位摆放（`Mod94Layout.BLOCKED`、`Mod94Run.HOST_POINTS`），正式接线要 fresh 的 lend / plan 参数和一个 place 步

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_94`（`e2b422bfe`） | 通过 36 项 | 0 |
| 同上 `-- test_mod_32` / `-- test_p07_loan_layout` | 通过 60 / 1324 项 | 0 |
| `godot --headless --path . --script res://tools/mod_94_layout.gd` | 开页 12 行 + 逐步摆 13 步 + 出发 / 撤离 / 初摆关 | 0 |
| `WARN_PORT=6088 bash tools/warnings.sh` | 只有基线 3 条 `bake.gd`，本卡 0 | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 快速层：待补记 | — |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；MOD-27 宿主与正式出发写盘；摆放后的移动 / 撤下仍走原 undo 与 move_bag

### 想请 Codex 定的四点

1. 推荐初摆关 = 借包照借、放在卸下栏（出发不放回就当场归还），而不是不借 —— 照这样？
2. 新借关的空布局让固定物与下一个号沿用原 fresh 的编号（跳过三只借包的号），读档、比对时号码不漂 —— 照这样？
3. 直接摆的自有包占推荐位之后的空字母（D、E、F…），不占 A / B / C，恢复推荐时照原规则退回货架 —— 照这样？
4. 出发前自有物同时在仓库副本和板上（原规则出发才搬走），守恒按「板上优先算一处」—— 照这样？

### 余量

本卡交出后，main `d83f5cc7a` 发布表里 claude-4 待接 MOD-95 → MOD-96，共 **2**（少于 3，请补单）。下一张 MOD-95。
