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
