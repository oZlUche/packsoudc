# MOD-63 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m63) · [接单流程](../../多线程接单方案.md) · [配测表](../../../reports/testing/2026-12-17-escape-growth-pairs.md#inputs)

## 认领

- 任务号与轮次：MOD-63 真实偷取后的升级资格与休息补次 · r1（三线第九次续单首单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `37e0c388`
- 认领时间：2026-12-17T23:43:09Z
- 基线 SHA：`0a7082228fcee687e08c1f7132476ab37c948a40`（#1908 MOD-57 头提交；`core/run/mod_57/`、50、42、28、30、31 与原演练只读）
- 配套测试：配测表 63 组 —— #1856 `a7f159cd4` MOD-30 + p07_action_choice / _practice，#1859 `53e42e932` MOD-31 + p07_action_ledger / _cards / _practice，#1866 `3fd39e475` MOD-28；只在临时副本取件，不提交
- 远端分支：`collab/mod-63-theft-growth-r1`，草稿 PR 目标 `collab/mod-57-choice-pool-r1`，候选勿合并
- 前卡：MOD-62（#1923）已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-63-evidence/`；新增 `core/run/mod_63/`、`tests/**/test_mod_63_*`、`tools/mod_63_*` 与对应 UID
- 交件点：A1 沿 Mod57Menu.look / go / pick / tidied / battle_over / face，直接用 s50.ledger 交 Mod31Ledger.open_up / pick / rest，不重复 request；未完成选物、整理、战斗时锁升级与休息；card.keep 与 rest.refill 分开；A2 E1 3/3 掷 21 取 13 留 12、实付后 2/3、下次普通升级留一手 3/4、合法休息 4/4，空池按实际费用、取消、写失败与重发，第二手 89 在 90% / 70% 分路，失手按实付记，强制迎战不重扣，开关四组合、两轮读档、同号恢复保留已得上限，无实付不得新获资格

## 交付

- 可测提交：`6f3b98ca3`（基线 #1908 `0a7082228`）
- 新增：`core/run/mod_63/` —— `Mod63Keys`（不新增开关：`card.keep` / `rest.refill` 归 MOD-31）、`Mod63Growth`（`busy` / `offer` / `pick` / `skip` / `rest` + 原样转交 MOD-57 的 `look` / `go` / `take` / `tidied` / `battle_over` / `face` / `facts`）、`Mod63Run`（存读即 `Mod57Run`，本卡不加存档字段；`HOST_POINTS`）；测试 `tests/run/test_mod_63_theft_growth.gd`；工具 `tools/mod_63_theft_growth.gd`；证据 `MOD-63-evidence/table.md`
- 配套文件不进本支：63 组副本 = 本支 + #1856 `a7f159cd4`（MOD-30、`p07_action_choice` 与 `_practice`，起点没有 `p07_action_choice`，按配测表取件）+ #1859 `53e42e932`（MOD-31 + 账本三件）+ #1866 `3fd39e475`（MOD-28），均含 UID。本支单跑 5 项（只核拒），配套 21 项
- MOD-57、50、42、28、30、31 与原演练一行没改

### A1 同一份账本，偷取只付一次

- 偷取、选物、整理、战斗结束、换敌全走 `Mod57Menu`（→ MOD-50 → `s50.ledger`）；升级与休息直接交 `Mod31Ledger.open_up` / `pick` / `skip` / `rest`，写同一份 `s50.ledger`（休息另写 `s50.rec31`），本层从不调 `P07ActionLedger.request`
- 留一手资格完全由账本首次实付决定：没付（含空池探明）就不出
- 锁：账本停在选物、整理、强制应战、已开战或求饶时，升级、选牌、跳过、休息都拒 `mod63:busy`（附阶段），回到页面或这一场结束后再领
- `card.keep` 只管供选与选牌，`rest.refill` 只管休息给不给回 1，两键独立；之后再关也不撤已得上限
- 写失败（升级 / 选牌 / 跳过 / 休息）= 零改动；同号重发照原服务（选牌回原结果、休息号只给一次）

### A2 E1 三步

| 步骤 | 余 / 上限 |
|---|---|
| 开局（两份踩点） | 3/3，普通升级不出留一手 |
| 首手掷 21 付 1，取 13 留 12，整理完 | 2/3 |
| 之后的普通升级选留一手 | 3/4 |
| 合法休息 | 4/4（同号再休息不给） |

- 选物中、整理中：升级与休息拒 busy，状态不动
- 第二手掷 89：开踩点 90% 中、关踩点 70% 失手转强制应战，两路都付 1 余 1；强制应战与战中锁；迎战付 0 余 1；打完可领且留一手仍在供选
- 空池：探明空不付，之后的升级照开但没有留一手（首次实付仍未发生）
- 取消休息不给不记；跳过升级什么都不拿
- 四组合（见 [table.md](MOD-63-evidence/table.md)）：全开 4/4；关补次 3/4（休息照常不给，原因 disabled）；关留一手 3/3（不供选、选拒 disabled）；全关 2/3。四组都两轮读档后上限不变、同号选牌结果不变；先拿到 4 再关两键，上限 4 不撤

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_63 test_mod_57 test_mod_50 test_layering`（本支 `6f3b98ca3`） | 通过 42 项、4 个套件（本卡 5：配套不在只拒） | 0 |
| `-- test_mod_63 test_mod_57 test_mod_50 test_mod_42 test_mod_28 test_mod_30 test_mod_31 test_layering`（63 组副本） | 通过 349 项、8 个套件（本卡 21） | 0 |
| `godot --headless --path . --script res://tools/mod_63_theft_growth.gd -- --out …`（63 组副本） | 四组合表 | 0 |
| 警告收集（63 组副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`6f3b98ca3` 独立工作树） | 通过 63043 项断言、452 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式背包与休息点由一线后接；锁住期间到来的升级由主机排队，本层只拒不存；求饶阶段同样锁（交 MOD-59）

### 想请 Codex 定的四点

1. 锁的阶段 = 选物、整理、强制应战、已开战、求饶；回到页面（back）、未开始、这一场结束可领 —— 照这样？
2. 锁住时升级只拒、由主机排队，本层不存待领 —— 可以？
3. 空池探明（不付）不算首次实付，留一手仍不出 —— 照这样？
4. 本卡不加存档字段，读档完全照 Mod57Run —— 可以？
