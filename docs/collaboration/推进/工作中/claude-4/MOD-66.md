# MOD-66 · 原地再挑战与离点恢复 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-66](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m66) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 53a34688 |
| 认领时间 | 2026-12-17 23:44 UTC |
| 基线 | `75b9262746e1e72c472870cd16c2a70d140afb68`（#1763，T28） |
| 分支 | `collab/mod-66-revisit-menu-r1` → `collab/p07-t28-revisit-trial-r1` |
| 临时配测 | MOD-30 [#1856](https://github.com/oZlUche/packsoudc/pull/1856)，只在临时副本取件，不合分支 |

## 写入范围

本记录与同级 `MOD-66-evidence/`；新增 `core/run/mod_66/`、`tests/**/test_mod_66_*`、`tools/mod_66_*` 及对应 UID。T28 样例、L2-13 行动选择、MOD-30 / MOD-47 实现、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：独立开关原地再挑战，移动、原地等待状态与基础迎战保留；新遭遇的可选行动经 MOD-30 过滤（缺席时按原版并说明），页面显示与执行同查。从 E 偷到首件并溜走的存档（余 1、倒计时 3、步数 0）：再挑战 → 免费逃 → B，原敌新遭遇、仍携首件、余 1、倒计时 2、步数 1；对照直接到 B、绕 A 返回。关再挑战仍可走，关逃跑不提供免费逃，禁偷保留首件。开关变化不撤回已付溜走、不重置原敌手序、物品和剩余次数，不写 MOD-47 账本。两次读回、换敌、旧页回调与连按不多走、不多开一场。

## 交件（2026-12-17）

- 可测提交：`79232c964`（基线 T28 `75b926274`；之后只加本记录与证据）。提交：认领 `e37bbc763` → A1 核心与测试 `254f9d7bf` → 工具 `2ddb570c0` → 警告清零 `79232c964`
- 新增：`core/run/mod_66/` —— `Mod66Keys`（一键 `action.rechallenge` = 原地再挑战；MOD-30 四键按路径交给它，不在 = 原选单，原因 `mod66:mod30_absent`）、`Mod66Config`（坏值只停本项 invalid、原演练不在 = absent、未知键留；MOD-30 键原样交 `Mod30Config`，不在时记为待接）、`Mod66Revisit`（恢复页 `page` 与确认 `go`：再挑战走原 `rechallenge`、移动走原 `walk`、新遭遇行动经 `Mod30Choice.view / why / intent_of / submit`；`again_why` / `move_why` / `act_why` 同时供页面与执行；页面戳 = 敌人实例 @ 遭遇号 @ 页版本；请求号去重）、`Mod66Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_66_revisit.gd`（单独 35 项，配 MOD-30 39 项）；工具 `tools/mod_66_revisit.gd`；证据 [table.md](MOD-66-evidence/table.md)（单独）、[table-with-mod30.md](MOD-66-evidence/table-with-mod30.md)（临时副本配 MOD-30 `a7f159cd4`）
- T28 样例、L2-13 演练与选单、MOD-30 / MOD-47 实现一行没改；不写 MOD-47 账本；配套只在临时副本 `checkout a7f159cd4 -- core/run/mod_30 tests/run/test_mod_30_action_choice.gd*`，未提交

### A1（亲测，T28 留点存档：E、余 1、倒计时 3、步数 0、携首件 c）

| 去向 | 终点 | 遭遇 / 敌人 | 随身 | 余量 | 倒计时 | 步数 |
|---|---|---|---|---|---|---|
| 再挑战 → 免费逃 → B | B | 第 2 次 / 原敌 1 | c | 1 | 2 | 1 |
| 直接到 B | B | 第 1 次 / 原敌 1 | c | 1 | 2 | 1 |
| 绕 A 返回 → 免费逃 → B | B | 第 2 次 / 原敌 1 | c | 1 | 0 | 3 |

- 全开与 T28 原样（`P07TrialRevisit.side`）一致
- 关再挑战：恢复页与确认同为 disabled（坏值 invalid），拒绝不写；仍可直接走 B
- 换开关看页：演练状态一字不变（已付溜走、敌人手序 1、首件、余 1、页版本）
- 新遭遇每个行动：页面原因 = 执行原因；敌人手序 1 不重置
- 配 MOD-30：关逃跑 → 新遭遇不列免费逃（off 记 disabled），确认免费逃拒绝、走不了（只剩迎战等），已付溜走不退（余 1），基础迎战照常；禁偷 → 新遭遇不列偷取，首件仍在，照样再挑战 → 免费逃 → B；再挑战与逃跑交叉关闭各自原因
- MOD-30 不在：选单照原版，写了的 MOD-30 键记为待接（`mod66:mod30_absent`）

### 连按、旧页、换敌、读回

- 连按同一确认：回首次回执，只开一场；旧页（新请求号、旧戳）再挑战或走：stale，不多开、不多走；新遭遇未脱身时走：no_stage
- 换敌后旧戳 stale，新敌人不算再挑战（no_stage）
- 每步后演练读回两次 + 本层读回两次 = 一次走完；读回后连按旧请求号仍回首次回执；开关（含坏值）与已答确认两次读回一致；旧档无 `mod66` = 全开；无请求号拒绝

### 阻断调用点

- 原 `rechallenge` 没有开关：恢复页显示与发送前问 `Mod66Revisit.again_why`；移动与迎战不动（`Mod66Revisit.BLOCKED`、`Mod66Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_66`（`79232c964`） | 通过 35 项 | 0 |
| 同上，临时副本配 MOD-30 `-- test_mod_` | 通过 96 项（MOD-66 39 + MOD-30 57） | 0 |
| 同上，临时副本 `-- test_p07_trial_revisit` | 通过 405 项、2 个套件 | 0 |
| `godot --headless --path . --script res://tools/mod_66_revisit.gd`（单独 / 临时副本） | 五种开关 × 三种去向 + 新遭遇选单 + 连按 / 旧页 / 换敌 / 读回 | 0 / 0 |
| `WARN_PORT=6035 bash tools/warnings.sh` | 只有基线 3 条 `bake.gd`，本卡 0 | 3 |
| 字集核对 | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层） | 通过 63458 项、448 个套件；非预期 ERROR 5 条全是基线「child window exclusive」 | 1 |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；恢复页接线与 MOD-47 账本组合归一线

### 想请 Codex 定的四点

1. 关逃跑后再挑战，新遭遇只剩迎战等行动、走不了 —— 这是「关逃跑不提供免费逃」的本意？还是应拒绝再挑战本身？
2. MOD-30 不在时照原选单并把它的键记为待接，而不是拒绝 —— 照这样？
3. 页面戳 = 敌人实例 @ 遭遇号 @ 页版本，任一变了即 stale —— 照这样？
4. 关再挑战时恢复页上的行动行（已结束一场）不另显示，确认行动回原选单原因 —— 照这样？

### 余量

本卡交出后，已发布、可按序接续的是 MOD-67 → 68，待接 **2**（少于 3，提前说明）。下一张 MOD-67。
