# MOD-14 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m14) · [四项答复](../../acceptance.md#encounter-12) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-14 遭遇候选接线 · r1（一线，MOD-13 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `9007b6ad`
- 认领时间：2026-12-18T08:16:58Z
- 基线 SHA：`636ad7e95f6e200d894748a3839d2ed5678ad8c6`（collab/p07-l1-22-four-second-r1）
- 远端分支：`collab/mod-14-encounter-host-r1`，草稿 PR 目标 `collab/p07-l1-22-four-second-r1`，候选勿合并
- 目标：取 #1802 456906c50 的 core/run/mod_12/、tests/run/test_mod_12_encounter.gd 及 UID；用 Mod12Config.from、query 解析，按 Mod12Run.stamp、save_of、load_into 显式保存与恢复；A1 去掉通用能力对大地试用总键的强绑，旧配置按原义迁移；A2 核逃跑与偷取四组合、未知敌、重返同点、已偷后存退、跳过与普通战斗
- 允许写入范围：本文件与同级 `MOD-14-evidence/`（含 `.gdignore`）；候选开局、遭遇状态、战前展示、战后实收与恢复入口的调用点；取件文件；新增 `tests/**/test_mod_14_*`、`tools/mod_14_*` 及 UID。不改信仰规则，不引入别版宿主，不改正式默认值
- 交件点：A1 解析与迁移 + 测试；A2 四组合与存退实跑

## 交件 A1/A2（r1）

- 取件 `9583bfae1`：#1802 456906c50 的 core/run/mod_12/（五文件 + UID）、tests/run/test_mod_12_encounter.gd（+UID），原样取入。
- 代码与测试 `c2839a923`。

### 接线

- **出发**：`GameFlow.begin` 在非教学章调用 `encounter_config_now()`，再用 `Mod12Run.stamp` 冻结进本趟。逃跑或偷取任一开着时，启动 `P07EncounterActions` 与 `P07TheftSettlement`；逐项关停由 `Mod12Gate` 负责。大地试用、暂避、狩猎、日神、十牌仍挂在 `settings.earth_trial` 下，没有改动信仰规则。
- **旧配置迁移**（`encounter_raw`）：
  - 本版有的项没写键时，取大地试用总键的值，开就是开、关就是关，即原义。
  - 写了键的逐项按键决定，这样去掉了通用能力对总键的强绑。
  - 坏值、旧键 `expedition_bags` 和未知键按 12 的规则处理，只收 `encounter.*` 与旧键。
  - 开发覆盖用替身 `encounter_switch`，同时兼读 `settings.module_switches`。
- **存读**：`RunState.to_dict` 单独存 `mod12` 一份（`Mod12Run.save_of`），`from_dict` 用 `Mod12Run.load_into` 读回。缺字段的旧档不补写，按默认处理；资格仍由各服务自己的本趟记录决定，所以总键关着的旧趟不会被补开。
- **入口**：`escape_view` / `escape_battle` / `rechallenge` / `steal_view` / `steal` / `steal_pick` 改走 `Mod12Gate`。
  - 胜利交尸体的钩子改为 `Mod12Gate.won_corpse`。
  - `retreat_reason` 只在逃跑开着时把固定战点的「退回」让给「逃跑」，所以关逃跑后照旧可以退回。
  - 战前页的四秒面板要先过 `encounter_four_second`，关掉时不建估算。
- **缺共享次数服务**：开关层返回 `block = no_pool` 时，界面写「缺少【随机应变】，这一手做不了」，与「次数不够」分开；直调会被拒，不锁、不扣。
- **缺版单列**：财富预览（L1-14）、战后实收（L1-15）、借包（L1-19）在本版不存在，记为 absent，不引入别版宿主。
- **改动 12 的一条断言**：`test_mod_12_encounter.run_saves` 原本断言「本版存档不带 module_inputs，读回 = missing」，这是按「未接线」写的；接线后改为「本趟存档直接带回快照」。

### 自测

| 套件 | 结果 |
|---|---|
| test_mod_14_encounter_host（迁移、出发冻结、四组合、关偷取完整战利品、未知敌与四秒、重返同点两次存读、已偷存退、缺次数提示、旧档不补开） | 66 项通过 |
| test_mod_12、test_layering、test_p07_encounter*/theft*/four*/andreus*（含 flow 界面）、test_prebattle_no_drop_249、test_fonts_168、test_theme | 965 + 504 项通过 |

全量（`c2839a923`）：506 套件 69028 项全部通过，SCRIPT ERROR 0。日志里的 ✗ 是地图校验器的预期负例。`tools/test.sh --full` 自带 `timeout 1800`，这次全量跑了 2362 秒，第一次被它截断、没有出总结；改为直接调用 run_tests.gd 并放宽上限后重跑。静态告警：warnings.sh 等收集器起来只等 3 秒，本机不够，收集器连不上；手动把等待改成 25 秒后收到 3 条，都是基线已有的 tools/field_kit/bake.gd INTEGER_DIVISION（#1364），本卡新增 0 条。两个工具问题都不在本卡写入范围内，没有修改，转报 QA 区。

### 给 Codex 的问题

1. 迁移规则定为「没写键 = 跟总键」。所以正式默认（总键关、没写键）下三项都关，与原版一致。如果希望新键在总键关时默认开，需要改成「默认开」并另行确认，因为那样会改变正式默认。
2. 十牌（含趁乱脱身、假退、抢先）和四秒预览依赖的 `P07AndreusTen` 仍挂在总键下。因此总键关时，单开 `encounter.four_second` 不会出现面板，资格按原版判断。
3. 缺共享次数服务的提示文案「缺少【随机应变】，这一手做不了」是草稿。
