# MOD-51 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m51) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-51 偷袭选单到首击自动结算 · r1（三线，MOD-50 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `8d889867`
- 认领时间：2026-12-17T22:01:00Z
- 基线 SHA：`cfe03022c8dbe707f82be82d9235b69b303eb80f`（#1874 MOD-41 记录提交；`core/run/mod_41/`、T26 演练与原服务只读）
- 配套测试：仅取 #1856 `a7f159cd49ccab660bd8b9a57a8c188c7689979d` 的 `core/run/mod_30/`、`tests/run/test_mod_30_*` 及 `core/run/faith/` 下 p07_action_choice_practice 脚本与随附 UID，只在临时副本配测，不提交；起点已有的 p07_action_choice.gd 保留；抢先只读 rush_ok
- 远端分支：`collab/mod-51-ambush-start-r1`，草稿 PR 目标 `collab/mod-41-wait-hit-r1`，候选勿合并
- 前卡：MOD-50（#1894）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-51-evidence/`；新增 `core/run/mod_51/`、`tests/**/test_mod_51_*`、`tools/mod_51_*` 与对应 UID
- 交件点：A1 Mod30Choice.intent / check 复核偷袭、敌、遭遇、费用、手序，只有原服务确认的偷袭进 Mod41Fight.fight，关 / 已偷 / 零余量 / 过期不伤不扣，普通迎战另走，同请求重放不扣不开战；A2 T26 普通偷袭敌余 140 敌先动乘机 +4、抢先敌余 160 我先动 +8、关乘机两路 0，补抢先无资格、同刻顺序、首击落空、换敌重放

## 交付

- 可测提交：`a92bc3e16`（基线 #1874 `cfe03022c`）
- 新增：`core/run/mod_51/` —— `Mod51Keys`（不新增键：`action.ambush` 归 MOD-30，`combat.wait_hit` 归 MOD-41；MOD-30 与 L2-13 演练按文件路径取，不在时操作拒 `mod51:mod30_absent`、不写）、`Mod51Config`（一份原始表并排解析成 `Mod41Config` 与 MOD-30 配置）、`Mod51Start`（`open` / `prac` / `look` / `go` / `plain_fight` / `facts`）、`Mod51Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_51_ambush_start.gd`；工具 `tools/mod_51_ambush_start.gd`；证据 `MOD-51-evidence/table.md`
- 配套文件不进本支：配套副本 = 本支 + #1856 `a7f159cd4` 的 `core/run/mod_30/`、`tests/run/test_mod_30_action_choice.gd`、`core/run/faith/p07_action_choice_practice.gd` 及 UID（另取 `tests/run/test_p07_action_choice_practice.gd` 只跑不提交；临时工作树）。起点已有的 `p07_action_choice.gd` 与 #1856 相同，保留。本支单跑 9 项（只核拒），配套副本 33 项
- MOD-41、T26、L2-17 原件一行没改；抢先只收 `rush_ok` 输入，不接 MOD-25 返修版

### A1 只有原服务确认的偷袭才开战

- 显示：`Mod30Choice.intent_of` 发意图凭据（敌、遭遇、阶段、手序、费用、概率、页版本），本层另附存档、趟与「存档@趟@敌@遭遇」位置
- 确认（`Mod51Start.go`）：同号已开战 → 同敌同遭遇按首次回执重放（不扣、不再开战，之后关乘机也不重算），换敌或跨遭遇拒 `mod51:stale`；凭据位置与现在不符拒 `mod51:stale`；其余交 `Mod30Choice.submit` 一次——关偷袭 `disabled`、已取 `stolen` / 旧凭据 `stale`、余量零 `left`、过期 `stale`、无凭据 `no_intent` 全在这里拒，不伤、不扣、不写 MOD-41 记录；演练已答过而本层无开战回执也拒（不补开战）
- 原服务确认 `act = ambush`、`outcome = battle` 才进 `Mod41Fight.fight`（开战号 `m51:位置:请求号`，按确认时的乘机开关定快照，战中自动结算）
- 普通迎战（`act = fight`）另走 `plain_fight`：同一场景双方出手，去掉偷袭那一行，敌 200 满血、不削血、不进 MOD-41 记录，乘机照开关——不拿 T26 的普通偷袭（敌余 140）冒充

### A2 两路、关乘机与边界

- 普通偷袭：付 1、余 2，敌余 140，敌 1.2 s 先动，首击 2.4 s 乘机 +4；抢先：付 1、余 2，敌余 160，我 0.9 s 先动，首击 +8；关乘机两路首击 +0，路线、敌余、先后手不变。逐事件与 MOD-41 原服务一致
- 普通迎战：付 0、余 3，敌 200，敌先动，乘机 +4（关 = 0）
- 抢先无资格（`rush_ok = false`）走普通：140、敌先动、+4；同刻 1.2 s：敌输入在先 +4、我输入在先 +8；首击落空：3.0 s 再中 +4；闪过敌击（抢先）：+8
- 换敌重放拒；走开再回来（新遭遇）的旧凭据拒，新凭据照开战；两次读回（演练、MOD-41 记录、回执、坏值键）一致，读回后同号重放不扣
- 证据第一节两路与迎战，第二节逐事件，第三节场景，第四节拒绝与重放

### 阻断调用点

- 固定战点页确认（`P07ActionChoicePractice.request` 经 MOD-30）与开战是两个宿主：改为只调 `Mod51Start.go`（`Mod51Start.BLOCKED`、`Mod51Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_51`（本支 `a92bc3e16`） | 通过 9 项（配套不在：只拒不写） | 0 |
| 同上（配套副本：本支 + #1856 `a7f159cd4`） | 通过 33 项 | 0 |
| 同上 `-- test_mod_41` | 通过 31 项 | 0 |
| 同上 `-- test_mod_30`（配套副本） | 通过 57 项 | 0 |
| 同上 `-- test_p07_action_choice`（配套副本另取原测试，只跑不提交） | 通过 187 项、2 个套件 | 0 |
| 同上 `-- test_p07_trial_initiative` | 通过 358 项、2 个套件 | 0 |
| 同上 `-- test_p07_andreus_combos` | 通过 1121 项、5 个套件 | 0 |
| 同上 `-- test_layering`（配套副本） | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_51_ambush_start.gd`（配套副本） | 四节表 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`a92bc3e16` 独立工作树） | 通过 62483 项断言、456 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；换敌用演练状态构造（演练只有一个敌人）；普通迎战的出手时刻借 T26 主场景的原始起手（1.2 s / 2.4 s）

### 想请 Codex 定的四点

1. 普通迎战按同场景去掉偷袭行、敌满血、乘机照开关结算 —— 照这样，还是迎战不算乘机？
2. 同号重放按本层开战回执、之后关乘机也不重算 —— 可以？
3. 演练已答过某请求但本层没有开战回执（如别处直接调了原演练）时拒、不补开战 —— 照这样？
4. 抢先资格只收 `rush_ok`，无资格的抢先按普通偷袭开战（不拒）—— 照 MOD-41 这样可以？
