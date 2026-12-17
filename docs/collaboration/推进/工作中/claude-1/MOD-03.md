# MOD-03 · claude-1 工作记录

[任务卡](../../发布/功能开关与背包决策.md#m03) · [共同交付要求](../../发布/功能开关与背包决策.md) · [设计答复](../../acceptance.md#feature-control) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-03 信仰独立开关和实局接入 · r1（一线，MOD-01 交件后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `feb595c1`
- 认领时间：2026-12-17T11:36:05Z
- 基线 SHA：`40243912981b89151de3a4504653f99038d65589`（L1-23）
- 远端分支：`collab/mod-03-faith-run-r1`，草稿 PR 目标 `collab/p07-l1-23-marcus-practice-r1`，候选勿合并
- 目标：A1 分开大地、狩猎、日神的试用与演练入口（各自独立开关），保留普通赐福与既有选牌；三神试用 8 组；全量赐福 / 强化 / 质变清单；旧 `earth_trial` 只作兼容输入。A2 只取 MOD-02 明确可测的文件，接入整理、遇敌重验、开战锁定、战后清本场覆盖与读回（MOD-02 未到先交 A1）
- 允许写入范围：本文件与同级 `MOD-03-evidence/`（含 `.gdignore`）；本候选设置（`core/settings/game_settings.gd`）、出发与续玩（`core/run/game_flow.gd`、`core/run/run_state.gd`）、地图背包、战前、对应试用与发现接线（`core/run/p07/`、`ui/game/p07_*`、万神院页调用点）；新增 `core/run/p07/faith_switches*.gd`、`tests/{run,ui}/test_mod03_*.gd`、`tools/mod03/` 及 UID。不动战斗公式、正式牌池及 MOD-02 原件
- 交件点：A1 开关拆分 + 8 组试用 + 清单；A2 MOD-02 接入（视 MOD-02 交件）

## 交件 A1（r1）

- PR [#1793](https://github.com/oZlUche/packsoudc/pull/1793) → `collab/p07-l1-23-marcus-practice-r1`，候选，勿合并。
- **A1 代码 SHA = `ef8196881`**（`d2a57221b` 功能与测试；`ef8196881` 只把 core 注释里的界面类名换成中文，过分层检查）。A2 未做：MOD-02（`collab/mod-02-bag-plan-r1`，到 `4ed975129` A2 可测）还没列出交一线的可取文件、接口与 SHA，按卡先交 A1，等它列出后续做 A2。

### 改动的共享文件

| 文件 | 改了什么 |
|---|---|
| `core/settings/game_settings.gd` | 新 `faith_switches`（独立键，未知键原样留）；旧文件只有 `earth_trial` 时迁移一次（八项都按它）；`earth_trial` 字段照留，只作兼容输入 |
| `core/run/game_flow.gd` | 出发时读一次配置、验依赖、拍快照进 `RunState.faith_switches`，四项实局试用各自起（关一项不影响其余；已确认的狩猎拜访照原承诺）；`faith_ready`、偏好行、暂避行改读各自开关；大地事件按快照；新 `faith_switch(id)`、`faith_services()` |
| `core/run/run_state.gd` | 新 `faith_switches` 与 `faith_on(id)`；和旧档推得出的一样就不写键；旧远征存档按大地试用状态补 |
| `core/run/p07/p07_pantheon_play.gd`、`p07_pantheon_groups.gd` | 目录每行按自己的开关（三神各一项，其余角色行归目录一项）；目录有行就给 |
| `ui/game/pantheon_panel.gd` | 「免费试摆」按大地演练一项 |
| `ui/game/p07_altar_preview.gd` | 神坛「查看改信」按这一局的大地试用快照 |
| `ui/game/settings_screen.gd` | 开发区原「大地试摆入口」换成八行，每行写配的值、实际值、原因 |
| 新 `core/run/p07/faith_switches.gd` | `P07FaithSwitches`：八项登记、解析、快照、读旧档、注入、开发表 |
| 新 `tests/run/test_mod03_faith.gd`、`tools/mod03/faith_catalog.gd` | 本卡测试与清单工具 |
| `tests/{run,ui}/test_p07_altar_preview.gd` | 「开关关」两处改成构造这一局出发时关着（快照语义） |

战斗公式、正式牌池、MOD-02 原件都没动。

### 八项登记

| 稳定 ID | 类型 | 硬依赖 | 负责模块 | 持久化 | 关掉时 |
|---|---|---|---|---|---|
| `faith.earth.trial` 大地试用 | 实局（快照） | 大地定义 | `P07EarthTrial` / `P07EarthEvents` / `P07EarthMemory` / 神坛改信预览 | `run.earth_trial`、`meta.earth_share` | 不附「分担防护」；万神院不给大地偏好行；神坛不给预览；发现与偏好原样留 |
| `faith.earth.avoid` 大地暂避 | 实局（快照） | 大地定义 | `P07EarthAvoid` | `meta.earth_avoid` | 万神院不给「下次暂避」；已选的留着，下一趟不复制 |
| `faith.hunt.trial` 狩猎试用 | 实局（快照） | 狩猎定义 | `P07HuntRun` / `faith_ready` | `run.hunt_run`、`meta.hunt_share`、`meta.visiting` | 不开新拜访与分标；已确认拜访照原承诺带完 |
| `faith.sun.trial` 日神试用 | 实局（快照） | 日神定义 | `P07SunRun` | `run.sun_run`、`meta.sun_share` | 不给借明；偏好原样留 |
| `faith.earth.practice` 大地演练 | 营地（现读） | 双盾与示例牌 | 目录大地行、万神院页「免费试摆」 | — | 不列 |
| `faith.hunt.practice` 狩猎演练 | 营地（现读） | 狩猎定义 | 目录狩猎行 | — | 不列 |
| `faith.sun.practice` 日神演练 | 营地（现读） | 日神定义 | 目录日神行 | — | 不列 |
| `faith.catalog` 其余角色演练 | 营地（现读） | — | 无信者、先手、分组里的其余角色（含马库斯）行 | — | 不列；三神行仍按自己的开关 |

默认八项全关（= 现行默认）。来源顺序：独立键 → 旧 `earth_trial`（原因 legacy）→ 默认。值不是布尔不启用；缺依赖只停那一项（原因 `missing:def:hunt` 等）。

### 结果（`tests/run/test_mod03_faith.gd`，24 项）

| 用例 | 结果 |
|---|---|
| 配置 | 默认全关；只有旧开关时八项全开；独立键压过旧开关；坏值；缺狩猎定义只停狩猎；迁移一次；未知键往返 |
| 三神试用 8 组 | 每组只建开着的那几项（和单开时一样）；快照、存读一致；中途全关这一局不变；账号偏好（`earth_share`、`hunt_share`、`sun_share`）不动 |
| 拜访与重开 | 狩猎确认拜访后关狩猎试用：只续这一次、照带分标；大地照自己的开关；结清；全关下一趟不建；重开下一趟再建 |
| 演练入口 | 全关不给目录；只开狩猎演练只有狩猎行；试用开关不带出演练行；只开其余角色三神行不列；暂避关着不给 |

改信（神坛预览）与首次发现：原 P07 用例照跑（`test_p07` 全部通过，见下）。

### 赐福 / 强化 / 质变清单

[`MOD-03-evidence/faith_catalog.md`](MOD-03-evidence/faith_catalog.md)（`tools/mod03/faith_catalog.gd` 只读牌表生成）：204 张，赐福 85、质变 56、强化 55、不进池 8。逐 ID 写类别、所属神、kind / 触发阶段、要不要操作、开关、硬依赖与尚未迁移。全部是正式牌池，按所奉之神与选牌出现，都还没有独立开关（本卡不动正式牌池）。牌表的 kind 只分到「神」这一级（187 张），逐张的具体触发时机没有从效果里细分，列为未覆盖。

### 命令

```
godot --headless --path . --script res://tests/run_tests.gd -- test_mod03 test_p07 test_settings test_pantheon
godot --headless --path . --script res://tools/mod03/faith_catalog.gd -- <out.md>
GODOT=/usr/local/bin/godot bash tools/test.sh --full
bash tools/warnings.sh
```

- 全量（`d2a57221b`，`--full`）：78208 项，1 项不过：分层检查抓到 `faith_switches.gd` 注释里写了界面类名；`ef8196881` 改掉后 `test_layering test_mod03` 2 套 36 项全过（没再跑全量）。其余只有基线噪声：5 条「exclusive child window」ERROR、退出时资源未释放。
- `tools/warnings.sh`：3 条，都是基线 `tools/field_kit/bake.gd`，本卡 0 条。

### 未覆盖

- A2（整理、遇敌重验、开战锁定、战后清本场覆盖、三场连续等）等 MOD-02 交出可取文件后做。
- 开发区八行没做中英三档图形与键鼠（开发区只有中文、只在开发包）；额外弹窗 0、玩家必要点击 0。
- 清单里逐张的具体触发时机（kind 为 god 的 187 张）。

## 交件 A2（r1）

- 按 [acceptance#bag-to-run](../../acceptance.md#bag-to-run) 只取一次：`856e7655b` 从 MOD-02 `ba77d580d` 取 `core/run/p07/p07_bag_plan.gd`（运行时接口）及 UID；测试依赖带入 `p07_bag_plan_practice.gd` 与 `tests/run/test_p07_bag_plan{,_a2}.gd`（含 UID）。8 个文件与 `ba77d580d` 逐字节一致（`git hash-object` 对 blob），`p07_bag_plan.gd` 在 `ba77d580d` 与交件头 `e5b4731a2` 之间无差异。演练窗口、MOD-02 工具与 UI 测试没取，演练窗不充当实局入口。
- **A2 代码 SHA = `03a91e9b2`**（`f37a3176b` 功能与测试；`6a4f6b15c` 补两个新文件的 UID；`03a91e9b2` 预设窗改用 UiTheme 组件、参数与测试变量改名）。

### 接线（实局）

| 文件 | 改了什么 |
|---|---|
| `core/run/run_state.gd` | 新 `bag_plan`：`intents`（P07BagPlan 意向形式）+ `off`（{battle, sun, hunt}，只管那一场）；没有不写键；读档 `load_bag_plan` 经 `intents_of` 校验，旧档缺键 = 空，坏值当没有；新趟为空 |
| `core/run/game_flow.gd` | `bag_plan_intents / bag_plan_set`（背包里改，没遇敌也能存，每下存档）；`bag_plan_override`（本场改动 = 原模块已绑这一场的 plan，或「本场不用」）；`bag_plan_rows` = `facts_of → resolve`；`bag_plan_off`（本场不用 / 撤回）；`bag_plan_apply`：开战那一刻来源为背包预设且合法的项用 `submit_args` 交原模块 `P07SunRun.submit / P07HuntRun.submit`，随后原有 `arm` 锁定；`bag_plan_locked` 只读记录开战那刻的方案与锁定值；战后（跳过回放也走）清 `off`；战前另选一项时清它的「本场不用」 |
| `ui/game/bag_window.gd` | 接受了借明或分标的一趟：背包窗多一枚「战术预设」签，开预设窗 |
| 新 `ui/game/p07_bag_plan_run.gd` | `P07BagPlanRun`：借明按实例（名字后 #编号区分同名件）、分标主 / 副目标偏好按按下先后排序；撤销、清空、收起；只改意向，不花费、不提交；另给战前键文字 `key_hint` 与「本场不用 / 恢复背包预设」键 `off_key` |
| `ui/game/prebattle_screen.gd` | 借明 / 分标键：本场选定照原样；否则写背包预设结果加「（背包预设）」或「本场不用」；弹出选择的底行多一枚「本场不用 / 恢复背包预设」（只在这一项有预设或已设本场不用时出现）；换装时键文字跟着重验 |

战斗公式、正式牌池、日神 / 狩猎规则、MOD-02 原件都没动。普通遭遇：战前不弹任何窗，焦点与按钮照旧，按一次「开战」即按方案锁定（额外弹窗 0、额外必点 0）；「只改本场」收在原有借明 / 分标键弹出的那一块里（默认收起）。

### 结果

`tests/run/test_mod03_bag_plan.gd` 54 项、`tests/ui/test_mod03_bag_plan_ui.gd` 31 项通过（`03a91e9b2` 复跑）；原有 `test_p07_bag_plan*`、`test_mod03_faith`、`test_p07_sun_run*`、`test_p07_hunt_run*`、`test_layering` 8 套件 352 项通过。

| 场景 | 实际结果 |
|---|---|
| 三场连战（借明，背包只配一次指定同名第二把） | 第 1、2 场来源 背包预设，开战锁定第二把（uid 8）；第 3 场前拿走那一把 → 原规则（`gone`），锁定为空，不转绑同名第一把，直接开战；每场打完锁定作废，预设原样留着。日志 `MOD03_A2_THREE [[1,"bag","",8,1,false],[2,"bag","",8,1,false],[3,"rule","gone",0,1,false]]`（场次、来源、原因、锁定 uid、到开战的点击、残留本场不用） |
| 本场改动 | 战前另选第一把 → 来源 本场改过；撤销 → 回背包第二把；本场不用 → 原规则（不回退背包），存读一样；恢复 → 背包；本场不用后又另选再撤销 → 回背包 |
| 同一点换对手 | 换成另一名对手的键不同 → 旧本场不用不算，按新对手重算背包；回到原对手那一场的改动还绑着 |
| 本场不用开战 | 锁定为空（原规则）；打完清掉 `off`，下一场回背包预设 |
| 分标（种子 143～162 找两样本领以上的对手） | 只排主目标 → 不拆分、不代选；排副目标 → 原推荐主目标 + 第一个合法副目标，开战锁定一致；主目标偏好对手没有 → 原规则；不认识的本领丢掉 |
| 存读 | 没有预设不写键；存读原样；旧档缺键 = 空；6 种坏值当没有；清空不留键；新出发为空 |
| 无预设 | `bag_plan_apply` 什么都不交；两局同种子打完逐项一致（旧路） |
| 不支付 | 有预设时开战交给原模块：除这一场的借明外，钱、体力、腰带、技能次数、信仰、实例编号、随机流都不变（消耗型的偷袭、脱身、信仰动作都不被预设触发） |
| 续玩同种子 | 存档 → 另一个 GameFlow `continue_run` 读回：预设一样、同一遭遇方案一样（不重扣、不再问）；两边开战锁定一样，打完整局 `to_dict` 逐项一致（战报、掉落；同进程两局共用实例号计数，读回那局从同一处数起） |
| 界面（真实正式局） | 背包窗有「战术预设」签；预设窗「不指定」+ 每件武器一键，同名两把 #33 / #34；指定第二把即存盘；改一把再撤销、清空再撤销都回到第二把；不动随机流；战前键「借明：长剑（背包预设）」；展开里「本场不用」→ 键「借明：本场不用」→ 再展开「恢复背包预设」；按一次「开战」就打、额外弹窗 0；开战锁定第二把；打完本场改动与锁定清掉、预设留着 |

截图（[a2/](MOD-03-evidence/a2/)，缩到 960 宽）：`tools/mod03/bag_plan_shot.gd`，日神 / 狩猎 × 中英 × 小中大（1600×1000）+ 英文大字窄窗 1280×800，每组 5 张：背包窗、预设窗、战前键、展开改本场、本场不用后。狩猎那张图上的对手只有一种本领，键照原规则写「分标」，展开说明原因。

### 命令（Godot 4.7.1.stable.official.a13da4feb）

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- /run/test_mod03_bag_plan` | 54 项通过，退出 0（[run_test.txt](MOD-03-evidence/a2/run_test.txt)） |
| `xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --script res://tests/run_tests.gd -- /ui/test_mod03_bag_plan_ui` | 31 项通过，退出 0（[ui_test.txt](MOD-03-evidence/a2/ui_test.txt)） |
| `godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_bag_plan /run/test_mod03 /run/test_p07_sun_run /run/test_p07_hunt_run /test_layering` | 8 套件 352 项通过 |
| `PACKSDC_TEXT_SIZE=<small/medium/large> xvfb-run -a -s '-screen 0 1920x1200x24' godot --path . --rendering-driver opengl3 --audio-driver Dummy -s res://tools/mod03/bag_plan_shot.gd -- <目录> <zh/en> [1600x1000/1280x800] <sun/hunt>` | 14 组退出 0，各 5 张 |
| 全量 `GODOT=/usr/local/bin/godot bash tools/test.sh --full`（`6a4f6b15c` 的 detached worktree） | 515 套件 78362 项，1 项未过：`test_theme` 的 add_theme_ 棘轮（80 处 > 75，新预设窗 5 处）；SCRIPT ERROR 0；非预期 ERROR 5 条都是基线的 exclusive 窗口；警告收集器那一轮没连上。`03a91e9b2` 改用 `UiTheme.vbox / hflow` 与石板内边距后，`test_theme`、两套本卡测试共 267 项通过 |
| `GODOT=/usr/local/bin/godot bash tools/warnings.sh`（`03a91e9b2`） | 只有基线 3 条 bake.gd INTEGER_DIVISION，退出 3 |

### 未覆盖

- 真人和实机；手柄（预设窗是开发风格的普通按钮，键盘可点，未做手柄焦点链）。
- 狩猎那张截图图上的对手只有一种本领，键照原规则；能拆分的对手由 `run_hunt`（种子 143～162）在实局覆盖，未截图。
- 演练（MOD-02 面板）与实战分开：本卡只验实战接线；演练窗口按 Codex 裁决不作实局入口。

### A2 问 Codex

1. 背包里的入口：放在地图背包窗查看方式那排小签里（「战术预设」，只在接受了借明或分标的一趟出现），开独立小窗。是否可以？还是要并进角色卡右栏？
2. 「本场不用 / 恢复背包预设」放在原借明 / 分标弹出那一块的底行，只在这一项有背包预设或已设本场不用时出现；没有预设时原来的「取消」就等于原规则。是否可以？
3. 开战那一刻由背包预设交给原模块 `submit`：存档里这一场的 plan 会和玩家战前亲手确认的一样写进 `sun_run.plan / hunt_run.plan` 再锁定。来源只在 `GameFlow.bag_plan_locked`（不存档）里分得清。战报要不要另记来源？
4. 分标预设只排主目标、不排副目标时不生效（按二线 A1 裁决「只排主目标时不拆分」）。预设窗现在不拦这种排法，只在摘要写「照原规则」。是否要在窗里明说？

