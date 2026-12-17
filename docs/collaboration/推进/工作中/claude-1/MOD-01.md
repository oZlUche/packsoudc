# MOD-01 · claude-1 工作记录

[任务卡](../../发布/功能开关与背包决策.md#m01) · [共同交付要求](../../发布/功能开关与背包决策.md) · [设计答复](../../acceptance.md#feature-control) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-01 战败保护分开运行 · r1（一线，T17 交件后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `e0b8435b`
- 认领时间：2026-12-17T10:55:46Z
- 基线 SHA：`ea5163fb6cec92c269c178845fed6195169fd0a2`（P06-4 r2）
- 远端分支：`collab/mod-01-protection-r1`，草稿 PR 目标 `collab/p06-4-open-parcel-r2`，候选勿合并
- 目标：免费点托付、信使远程托付、托付扩容科技、牺牲匣、旧包归架、遗失包裹及试发拆成可单独关闭的玩法；两个托付入口只依赖同一保管服务；战败结算按既有顺序、同一件只一个去向；关闭期间旧未开包冻结
- 允许写入范围：本文件与同级 `MOD-01-evidence/`（含 `.gdignore`）；新增保护配置、测试、工具（`core/run/p06/`、`tests/{run,ui}/test_mod01_*.gd`、`tools/mod01/` 及 UID）；按需修改 `core/settings/game_settings.gd`、`core/run/game_flow.gd`、`core/run/run_state.gd`、`core/run/run_result.gd`、`core/run/p06/*`、`core/run/p06_parcel_*.gd`、`core/run/modules/safe_module.gd`、开发设置（`ui/game/settings_screen.gd`）与本卡入口（信使、地图、保管箱界面）。首报列实际改动的共享文件。不动 P05 整合或修复分支，保留已合修复
- 交件点：A1 拆分与配置快照（逐项关闭）；A2 实际战败同一批物品的去向与包裹模块独立；A3（卡内第 3 条）关闭期冻结、恢复、16 组穷举与逐项对照

## 首报 · 实际改动的共享文件

| 文件 | 改了什么 |
|---|---|
| `core/settings/game_settings.gd` | 新 `p06_switches`（独立键，未知键原样留）；旧文件只有 `p06_entrust` 时迁移一次（只给候选三项）；`p06_entrust` 字段和键照留（旧键单独存在的兼容） |
| `core/run/game_flow.gd` | 出发时 `p06_snapshot()` 读一次配置、验服务、拍快照进 `RunState.p06_switches`；试发、远程托付三个入口、包裹放置、结算是否动包裹都改读快照；`safe_size(snap)` 按扩容项；新 `p06_services()`、`remote_on()` |
| `core/run/run_state.gd` | 新 `p06_switches` 与 `p06_on(id)`；存读：和旧 `p06_parcel` 推不出时才写 `p06_switches` 键（默认配置旧档逐字节不变）；旧远征存档按出发时的总开关补 |
| `core/run/run_result.gd` | 去向先锁已托付，再旧包归架、匣；匣、归架各按快照，关着当普通包 |
| `core/run/modules/safe_module.gd` | `entrust_at` 看免费点一项（远程不受影响） |
| `core/run/p06/map_parcels.gd` | `active_for(map, departed_on, meta)`：只按出发快照（去掉「此刻开着」与「同图已有包也覆盖」） |
| `ui/game/settings_screen.gd` | 开发区原「P06 托付试验」一个开关换成七行，每行写配的值、实际值、原因；写独立键，下趟生效（导出包没有开发区） |
| `ui/game/map_screen.gd` | 背包右键「远程托付」按这一局的快照给 |
| 新 `core/run/p06/switches.gd` | `P06Switches`：七项登记、解析、快照、读旧档、注入、开发表 |
| 新 `tests/run/test_mod01_protection.gd` | 本卡测试 |

P05 整合、修复分支没动。

## 交件（r1）

- PR [#1785](https://github.com/oZlUche/packsoudc/pull/1785) → `collab/p06-4-open-parcel-r2`，候选，勿合并。
- **代码 SHA = `aae1058ed`**（A1～A3 一起）。

### 七项登记（`P06Switches.SPECS`）

| 稳定 ID | 默认 | 候选 | 硬依赖（服务） | 负责模块 | 持久化 | 关掉时 |
|---|---|---|---|---|---|---|
| `p06.free_entrust` 免费点托付 | 开 | 否 | 保管服务 | `SafeModule.entrust_at` | 远征存档 `modules.safe` | 免费撤离点不开托付；已交出的照旧结算 |
| `p06.remote_entrust` 信使远程托付 | 关 | 是 | 保管服务 | `GameFlow.remote_*` → `SafeModule.remote_*` | `modules.safe.remote_used` | 不给远程；已送出的照旧 |
| `p06.entrust_capacity` 托付扩容 | 开 | 否 | 局外存档 | `GameFlow.safe_size` | `meta.safe_bonus` | 基础容量；科技等级照留；续玩旧格子不裁 |
| `p06.sacrifice_box` 牺牲匣 | 开 | 否 | — | `RunResult.settle` | — | 匣当普通包 |
| `p06.homing_pack` 旧包归架 | 开 | 否 | — | `RunResult.settle` | — | 旧包当普通包 |
| `p06.lost_parcel` 遗失包裹 | 关 | 是 | 局外存档 | `P06MapParcels` / `P06ParcelTrip` | `meta.map_parcels` | 不生成包和线索；旧未开包冻结 |
| `p06.trial_grant` 试发 | 关 | 是 | 物品定义 | `GameFlow._grant_trial_bags` | — | 开局不发试验包 |

默认值 = 改前的行为（正式默认没改）。各项之间没有硬依赖：两个托付入口只依赖同一个保管服务；扩容只改保管容量。配置来源顺序：独立键 → 旧总开关（只给候选三项，原因写 legacy）→ 默认。值不是布尔：候选不启用，正式项取默认（原因 bad_value）。缺服务：只停用到它的项（原因 `missing:safe` 等）。

**依赖图**：免费点、远程 → 保管服务（`SafeModule`）；扩容 → 局外存档；包裹 → 局外存档；试发 → 物品定义；匣、归架 → 无。结算顺序：托付 → 归架 → 匣 → 剩下的真实损失交包裹（启用时）。

### 结果（`tests/run/test_mod01_protection.gd`，125 项）

| 用例 | 结果 |
|---|---|
| 配置 | 默认 7 项 = 现行；独立键压过旧总开关；坏值；缺保管服务只停两个托付入口；旧文件迁移一次；未知键存读往返保留；旧远征存档补快照 |
| 出发快照 | 中途改设置这一局不变（下趟生效）；存读原样；默认配置不写新键 |
| 逐项关闭 | 关免费点：撤离点不开托付，信使远程照常；关远程：免费点照常；关扩容：基础容量、`safe_bonus` 不动；关试发：地上没有试验包；扩容开：基础 + 科技 |
| 同一批战败 | 全开：甲托付、乙牺牲、丙损失入包、匣消耗、旧包归架，包里没有甲乙；关包裹：甲乙仍受保护、丙普通损失、不生成包和线索；只开包裹（托付、匣、归架关）：五件都是普通损失，包裹模块照常入包 |
| 冻结与恢复 | 先败一次有包 → 关包裹出发：不放、不显示、不能开、没线索；关着再败：旧包原样不被覆盖；独有占用不变 → 重开：同一个包回到地图 |
| 16 组 | 免费点 × 远程 × 扩容 × 包裹，每组：撤离点托付、远程、保管容量、战败入包各自只看自己那一项；快照存读不变 |

### 改了的原用例（按本卡新语义）

| 原用例 | 原断言 | 现在 |
|---|---|---|
| `test_p06_map_parcels.run_switch` | 关着但同图有包：照真实失败覆盖 | 旧包冻结，不被覆盖 |
| 同上 | 出发关着、结算时开着：也算 | 按出发快照，不算（下趟生效） |
| `test_p06_parcel_trip.run_reload_and_cancel` | 开关关了照样放、照样能开 | 改成开关开着走原流程；关着的冻结另在本卡测试 |
| `test_p06_entrust.run_reject` | 中途关掉试验开关：预览和确认都不开 | 这一局按出发快照照旧，旧凭据照样不认 |

请 Codex 确认这四处按卡改的语义。

### 命令

```
godot --headless --path . --script res://tests/run_tests.gd -- test_mod01 test_p06 test_settings
GODOT=/usr/local/bin/godot bash tools/test.sh --full
bash tools/warnings.sh
```

- 全量（`aae1058ed`，`--full`）：450 套、61030 项全过，SCRIPT ERROR 0、非预期 ERROR 0；退出码 1 只因静态警告：`tools/warnings.sh` 3 条都是基线 `tools/field_kit/bake.gd` 的 INTEGER_DIVISION，本卡 0 条。
- 定向：`test_mod01` 125 项；`test_p06 test_settings` 11 套 843 项。

### 未覆盖

- 额外弹窗 0、玩家必要点击 0（没有新的玩家界面；开发区七行只在开发包里）。
- 写失败、仓满、受限恢复、跨图、重复结算：本卡没改这些路径，靠 P06 原用例（全量里照跑）；没有逐项在 16 组里再做。
- 开发区七行没做中英三档图形与键鼠（开发区只有中文、只在开发包）；真人与实机后测。
