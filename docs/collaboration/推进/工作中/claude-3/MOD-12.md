# MOD-12 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m12) · [接口与交付](../../发布/模块化核查与分批改造.md#接口与交付) · [共同交付要求](../../发布/功能开关与背包决策.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-12 遭遇与借包适配 · r1（三线，MOD-09 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `feaa109b`
- 认领时间：2026-12-17T12:27:59Z
- 基线 SHA：`636ad7e95f6e200d894748a3839d2ed5678ad8c6`（L1-22）
- 远端分支：`collab/mod-12-encounter-r1`，草稿 PR 目标 `collab/p07-l1-22-four-second-r1`，候选勿合并
- 目标：按本版实际存在的财富预览、战后实收、逃跑再入、偷取结算、四秒预览逐项适配开关；遭遇身份与共享次数作为只读服务输入；借包按 L1-19 单独对照，不搬别版代码；沿用既有角色与可见性资格
- 允许写入范围：本文件与同级 `MOD-12-evidence/`（含 `.gdignore`）；新增 `core/run/mod_12/`（含 UID）、`tests/**/test_mod_12_*.gd`、`tools/mod_12_*`。不改宿主、全局翻译、正式内容、正式默认值或他人分支
- 交件点：A1 遭遇身份 / 共享次数只读输入与逐项开关（替身 + 本版真实服务）；A2 关财富显示不改实收、关四秒不改实际行动且未知敌不泄露、旧存档待结偷取只扣一次、借包关停保留归还，交 14 分版本清单与实测差异

## 交件（A1 + A2）

- 可测提交 `456906c50`（原 `6f7a010e6` 只改了 `Mod12Run.HOST_POINTS` 一行文字，见快速层行）。只新增 `core/run/mod_12/`（5 个脚本 + UID）与 `tests/run/test_mod_12_encounter.gd`；**宿主、翻译、正式内容、正式默认值零改动**，无界面改动（无截图）。证据：[MOD-12-evidence/inventory.md](MOD-12-evidence/inventory.md)（交 14 的分版本清单与实测差异、L1-19 对照）。

### 入口

```gdscript
var cfg := Mod12Config.from(raw)            # 本版三项默认开；不在本版的三项一律关（absent）；非布尔沿用开（invalid）；expedition_bags 旧键迁移；未知键保留
Mod12Run.stamp(run, cfg) / Mod12Run.config_of(run)   # 快照在 module_inputs["mod12"]；旧档没有 = 默认，source 记 missing
Mod12Facts.of(run)                          # 只读：on / andreus / pool / left / cap / node / enemy / enc / stage / ver / hand / stolen
Mod12Gate.escape_view / escape / rechallenge / steal_view / steal / pick / won_corpse / four_second(run, cfg, …)
```

### 规则（`Mod12Gate`）

- 关逃跑：照旧「退回」，不留人、不再入；偷取照常（偷取只看自己的资格）。
- 关偷取：拒绝在锁定之前 → 不锁、不掷、不扣、不写；打赢交原尸体（完整原战利品）；逃跑照常，偷没发生所以是白逃（0 次）。
- 缺共享次数（没有随机应变）：只挡要扣次数的行动（价目表 `L.COST`：偷取、偷后脱身），页上标 `block: no_pool`；白逃、普通逃跑照常。
- 已结过的请求号（本趟账本 `done` 里有）不看开关，按原凭据回原结果、不再扣；已付的候选总能拿完。所以旧档待结偷取只扣一次，读档后关偷取也只是挡新的。
- 关四秒：只回 `{shown, why}`，不建估算、不读敌人；开着沿用本版资格（安德烈乌斯、固定战、有敌人），没敌人的点不给、不估算。

### 交 14 的接线点（`Mod12Run.HOST_POINTS`）

| 宿主位置 | 换成 |
|---|---|
| `GameFlow.escape_view / escape_battle / rechallenge` | `Mod12Gate.escape_view / escape / rechallenge` |
| `GameFlow.steal_view / steal / steal_pick` | `Mod12Gate.steal_view / steal / pick` |
| `RunState` 注册的 `won_corpse` 钩子（P07-L1-17） | `Mod12Gate.won_corpse` |
| 战前屏 `P07FourSecondPanel.for_page` | 先查 `Mod12Gate.four_second` |
| `GameFlow.begin`（`P07EncounterActions.start` 之后） | `Mod12Run.stamp` |
| `RunState.to_dict / from_dict` | 本版**不存** `module_inputs`：带上 `Mod12Run.save_of`，读档后 `Mod12Run.load_into` |

### 卡上逐行实测（free_mode，安德烈乌斯，第一个普通战点，掉落固定）

| 卡上要求 | 结果 |
|---|---|
| 遭遇身份与共享次数作只读输入 | `Mod12Facts.of` 两次读到的一样；读前读后遭遇记录、偷取记录、技能次数、`loot_commits` 一字不差；身份、接敌号 = 本版 handoff，次数 = 技能真实次数 |
| 关逃跑仍可在有资格时偷取 | 逃跑不给、硬按拒绝且一格不动、再入关；偷取照给、照结，只扣 1 次，同凭据再按回原结果不再扣 |
| 关偷取不扣共享次数且保留完整战利品 | 偷取不给、硬按拒绝；次数不变、没有锁定批次；胜利战利品 = 同种子开着没偷的那一局 |
| 缺共享服务只停依赖它的行动 | 拿掉随机应变：偷取拒绝（no_pool）且不锁不写；白逃照给、照结（人留在点上） |
| 关财富显示不改实收 | 本版没有财富预览、战后实收（L1-14 / L1-15 不是 L1-22 的祖先）：登记为不在，查询关、原因 absent；无可测 |
| 关四秒预览不改实际行动、未知敌不泄露 | 关：只有 shown / why；开：有估算，算两次（含抢先）本趟存档一字不差；看过与关掉两局逃跑的成败、掷点一样；无敌人的点不给、不估算；马库斯不给 |
| 旧存档待结偷取按原凭据只扣一次 | 偷中后存读（去掉快照 = 旧档）：按默认开；再关偷取，原凭据回同样候选、不再扣，候选拿得到，新偷取被挡；全程只扣 1 次 |
| 借包关停保留归还 | 见证据 L1-19 对照：关停不再借，已借的照还，凭标记不读开关 |
| 交 14 分版本清单与实测差异 | [inventory.md](MOD-12-evidence/inventory.md)；清单与实查逐项一致（测试断言） |

### 命令与退出码（Godot 4.7.1 stable a13da4feb，Linux）

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_12` | 1 套件 80 项断言通过 | 0 |
| L1-19 `4bd2d9b4b` 临时副本跑探针 `-- test_mod12_probe_bags` | 12 项通过（探针已删） | 0 |
| 告警（warnings.sh 同步骤，收集器先等 25 s） | 3 条全是基线 `tools/field_kit/bake.gd` INTEGER_DIVISION，新增 0 | — |
| 快速层 `bash tools/test.sh`（分离 worktree，`6f7a010e6`） | 68961 项断言 1 项未过：依赖方向检查（core 不许出现界面类名）抓到 `Mod12Run.HOST_POINTS` 文字里写了界面类名；已改成文件路径（见下行），其余全过；另有 5 条基线「child window exclusive」ERROR 与 3 条 bake.gd 告警。第一次跑因与其他 Godot 同时跑超过 1800 s 上限被杀，重跑才出结果 | 1 |
| 修后重跑 `test_layering` / `test_mod_12`（`456906c50`） | 通过 12 项 / 80 项 | 0 |

### 构造 / 真实 / 未接

- 真实：正式章节与角色、本版 `P07EncounterActions` / `P07TheftSettlement` / `P07FourSecond`、真实胜利结算（`_settle_won`）、RunState JSON 存读。
- 构造：缺共享次数用一份空技能表替身；「旧档」= 存读后删掉快照；无敌人的点是手建的空点；接线后的存读用测试里带快照的包装（宿主本版不存 module_inputs）。
- 未接：没接进 GameFlow / 战前屏；**未在 main 生效**。本版不在的三项不推断已在别的分支接线。

### 观察（交检验区）

- L1-22 的 `RunState.to_dict` 不存 `module_inputs`：任何「本趟冻结」的模块开关在这一版存读后都会丢，接线要补存档位（已列进接线点）。
- 三项共用宿主候选开关 `earth_trial`，且偷取的 `on()` 依赖逃跑的本趟记录；所以关逃跑只能在调用层挡，不能把遭遇记录关掉（关了偷取也没了）。

### 请 Codex 定

1. 关逃跑时「再次挑战」也一起关（逃不掉就不会站在点上）。是否同意？
2. 缺共享次数时偷取按钮保留但灰掉（带 no_pool），而不是整个不给。是否同意？
3. 旧档里已经锁过批次又关了偷取：打赢仍按本版规则去掉已偷走的那件（东西已经在玩家手里）。是否同意？
4. 关四秒预览时战前屏整块不出现（不留「已关闭」提示）。是否同意？

### 余量

- 本版不在的身家预览、战后实收要等各自那条线的版本再适配；借包只交了对照，不在本卡改。
