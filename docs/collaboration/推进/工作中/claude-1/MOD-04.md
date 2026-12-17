# MOD-04 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m04) · [接续范围](../../发布/模块化核查与分批改造.md#switch-follow) · [共同验收](../../发布/功能开关与背包决策.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-04 配置快照与存档 · r1（一线，MOD-03 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `1524ce4a`
- 认领时间：2026-12-17T12:51:38Z
- 基线 SHA：`df2d6ca138275d45968c9062003f9a6664679746`
- 远端分支：`collab/mod-04-switches-r1`，草稿 PR 目标 `main`，候选勿合并
- 目标：A1 在既有设置、开发面板、RunModules、RunState 安装与读写、RunSave 上补可导出的有效清单（稳定 ID、配置值、运行值、原因、依赖、生效点），覆盖缺服务、循环依赖和坏值，不暗开；A2 保留 16 项暂停恢复、首次启用与续玩跟随，核只改本局与持久修改、写失败回滚、回调绕不过暂停、未知键 / 暂停中 / 运行中同档两次存读，交全关一趟证据与供 07、10、13、14 取用的最小接口、键表与版本
- 允许写入范围：本文件与同级 `MOD-04-evidence/`（含 `.gdignore`）；`core/settings/`（设置）、现有开发面板（`ui/game/settings_screen.gd`）、`core/run/modules/run_modules.gd`、`core/run/run_state.gd` 安装与读写、`core/run/run_save.gd`、本卡专属配置文件；新增 `tests/**/test_mod_04_*`、`tools/mod_04_*` 及 UID。不改正式默认值、战斗、其他线文件
- 交件点：A1 有效清单 + 诊断 + 测试；A2 暂停 / 续玩 / 存读组合 + 全关一趟 + 交 07/10/13/14 的接口表

## 交件 A1（r1）

- 提交：代码 `3dd3afec6`；吸收 main [#1816](https://github.com/oZlUche/packsoudc/pull/1816) 的 `542e0f3ce`（cherry-pick，面板文案「步」、字集「餐」、共用写法、警告注解，按 [acceptance 合并回读](../../acceptance.md) 保留 main 版设置页）；改名去警告见本节下一提交
- 新增 `core/run/modules/module_manifest.gd` `RunModuleManifest`（`VERSION` 1）
  - `resolve(raw, bad, deps, services, known)` → `{rows: {id: {configured, on, reason, deps}}, unknown}`：先判坏值（非布尔一律按关，原值照列）、显式关、缺服务，再判循环依赖、缺依赖（`missing:<id>`），关项绝不被依赖暗开
  - `rows(settings, run)`：16 个稳定 ID + 未知键，补运行值（`not_installed` / `disabled` / `paused` / `no_run`）与生效点（现有 16 项均为 `follow`：开局与正式续玩跟随设置，开发面板在两次操作间切换）
  - `table(list)` 输出 Markdown；现有 16 项无硬依赖（DEPS 空表），诊断路径由测试注入依赖与服务覆盖
- `GameSettings.module_switch_bad`：读设置时记下非布尔原值（不写回），面板状态显示「坏值按关」，点切换即清除坏值记录
- 开发面板加「复制有效清单」（`ModuleSettingsPanel.copy_manifest()`，写剪贴板并返回文本）
- 测试：`tests/run/test_mod_04_manifest.gd` 29（run_config / run_deps / run_runtime），`tests/ui/test_mod_04_panel.gd` 6
- 工具：`tools/mod_04_manifest.gd ['<json>']` 打印配置表与开局后表；样本 [默认](MOD-04-evidence/a1_default.md)、[混合坏值与未知键](MOD-04-evidence/a1_mixed.md)
- 全量（`3dd3afec6`，基线 df2d6ca13）：60714 项断言，只红 3 个基线既有项（字集「餐」、「行动点」退役、add_theme_ 棘轮 82>75，全部来自 #1795，main 已由 #1816 修复）；cherry-pick 后这 3 个套件 + 本卡两套件 354 项全过；静态警告 0

## 交件 A2（r1）

- 提交：代码与测试 `db4fbba21`
- 沿用 16 项暂停恢复、首次启用与续玩跟随（acceptance「撤销仅五项可暂停的旧限制」），未改既有语义；本卡只补接口、版本、显式清除与组合证据
- 新增
  - `RunModuleManifest.view(run)` → `{version, on: {id: bool}, reason: {id: 原因}}`；`RunModuleManifest.is_on(run, id)`。无局一律关（`no_run`）
  - 存档写 `module_manifest`（= `VERSION` 1）；`RunState.module_manifest` 读回，旧档为 0、按 v1 解释，再存写当前版本
  - `RunState.drop_module_state(key)`：显式清除未装载 / 未知模块的存档数据；已装载模块拒绝（自己管状态）
- 测试 `tests/run/test_mod_04_pause.gd` 125 项（[输出](MOD-04-evidence/a2_pause_test.txt)）
  - `run_live_and_persist`：`RunState.set_module_enabled` 只改本局、不写设置；`GameFlow.set_module_enabled` 写设置并暂停本局；设置写失败（不可写路径）返回 false、共享设置回滚、本局不变（暂停与恢复两个方向）；正式续玩按共享设置，不带本局暂停
  - `run_bypass`：逐条模块 hook（含猎手）暂停即不可达、恢复即回来；暂停前取到的腰带 / 增益 / 经验引用直接调写入口全部拒绝、存量不动；`X.of(run)` 取不到；信号照发不推进暂停模块；恢复复用原实例
  - `run_mixed_save`：同一档含未知模块数据与设置里的未知开关键、暂停中的经验 / 腰带 / 托付 / 倒计时、运行中的增益与猎手，加一笔待结交易；两次存读（每次间隔走 5 步）后：暂停原因、运行中状态、未知数据与键、交易、托付结算、版本号均原样；恢复四项只发四次事件（重复恢复 / 暂停不重发）；经验 9、腰带 3、托付封存原样，倒计时不补算 10 步；清除未知数据后两次存读不复活；空表正式读档不带回存档里的未知开关；回放（不传当前配置）按存档快照仍暂停；去掉开关字段的旧档可读、版本 0、再存写 1
  - `run_all_off_trip`：设置 16 项全关，GameFlow 正式开局（无模块实例、无猎手），选落点、走到最近撤离点、撤离、结算成功
  - `run_view`：接口与暂停 / 未安装同步
- 全量（`db4fbba21`）：443 套件 60839 项断言全过，SCRIPT ERROR 0、非预期 ERROR 0；静态警告 0

### 交 07、10、13、14 的最小接口与键表（v1）

| 用途 | 调用 | 说明 |
|---|---|---|
| 预览、提交前查 | `RunModuleManifest.is_on(run, id)` | 只读本局事实，不读开发设置；预览与提交各查一次 |
| 整表 | `RunModuleManifest.view(run)` | `{version: 1, on, reason}`；原因：`""` 开、`paused`、`not_installed`、`disabled`、`no_run` |
| 设置侧诊断 | `RunModuleManifest.rows(settings, run)` / `resolve(...)` | 原因：`off`、`bad`、`missing:<id>`、`cycle`、`service`、`unknown` |
| 本局切换 | `RunState.set_module_enabled(id, on)` | 不写设置；`module_enabled_changed(id, on)` 每次真实切换发一次 |
| 持久切换 | `GameFlow.set_module_enabled(id, on)` | 先写设置，失败回滚、不动本局 |
| 清未知数据 | `RunState.drop_module_state(key)` | 仅未装载 / 未知键 |
| 计时 | `RunState.module_actions(id, total)` | 暂停期间不计，跨存读只扣一次 |

| 键 | 类别 | 有状态 | 生效点 |
|---|---|---|---|
| `safe` `node_storage` `buff` `belt` `wear` `growth` `commission` `meal` `level` `food` `altar` `countdown` | 标准模块 | 是（`modules.<id>`） | follow |
| `crafting` `honor` | 标准模块 | 否（状态在物品与棋盘上） | follow |
| `hunters` `erosion` | 难度机制 | 是（独立存档键） | follow |

现有 16 项无硬依赖。新增键先登记到 `STANDARD` / `MECHANICS` 与 `DEPS`，升 `VERSION`；未知键在设置与存档里原样保留。

### 待 Codex 确认

1. 「显式清除」本卡理解为：共享设置清空后正式续玩不带回存档快照里的旧键（既有行为）+ 新增 `drop_module_state` 清未装载模块数据。若指的是别的入口请指明
2. 版本号只记在存档与 `view`；回放按存档快照读开关（既有），未单独校验版本不一致的拒绝路径
