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
