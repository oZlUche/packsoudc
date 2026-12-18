# MOD-47 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m47) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-47 行动选单到共享次数结算 · r1（三线，MOD-45 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `8c1a7f19`
- 认领时间：2026-12-17T21:07:24Z
- 基线 SHA：`52fd69c502a7a925bb45a0d90dfc5eda3edbba10`（#1859 MOD-31 交付记录提交；`core/run/mod_31/` 与行动账本原件只读）
- 配套测试：仅取 #1856 `a7f159cd49ccab660bd8b9a57a8c188c7689979d` 的 `core/run/mod_30/`、`tests/run/test_mod_30_*`、`core/run/faith/p07_action_choice*.gd` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-47-choice-ledger-r1`，草稿 PR 目标 `collab/mod-31-action-ledger-r1`，候选勿合并
- 前卡：MOD-45（#1884）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-47-evidence/`；新增 `core/run/mod_47/`、`tests/**/test_mod_47_*`、`tools/mod_47_*` 与对应 UID
- 交件点：A1 选单（Mod30Choice.view / intent）由 P07ActionLedger 的敌人、遭遇、阶段、手序、余量生成，提交先认已结请求、再核动作费用对象版本，只由账本 request 记一次实付；A2 3/3 分路、Mod31Ledger.rest 休息补次对照、旧价换敌零次写入失败与两次读回

## 交付

- 可测提交：`16839174e`（基线 #1859 `52fd69c50`）
- 新增：`core/run/mod_47/` —— `Mod47Keys`（不新增键：`action.escape` / `action.steal` / `action.ambush` / `action.feint` 归 MOD-30，七张牌与 `rest.refill` 归 MOD-31；MOD-30 按文件路径取，不在时选单与提交拒 `mod47:mod30_absent`）、`Mod47Config`（一份表拆两边，坏值只停本项）、`Mod47Turn`（`snapshot` / `view` / `ids` / `intent` / `submit`，收尾 `took` / `tidied` / `dropped` / `battle_over` / `ransom_done`，升级与休息 `open_up` / `pick` / `rest`）、`Mod47Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_47_choice_ledger.gd`；工具 `tools/mod_47_choice_ledger.gd`；证据 `MOD-47-evidence/table.md`
- MOD-30 文件不进本支：配套副本 = 本支 + #1856 `a7f159cd4` 的 `core/run/mod_30/`、`tests/run/test_mod_30_action_choice.gd`、`core/run/faith/p07_action_choice.gd`、`p07_action_choice_practice.gd` 及 UID（临时工作树，不提交）。本支单跑 26 项（不在 → 只拒不写），配套副本 73 项
- 原账本、MOD-31、MOD-30、L2-13 选单一行没改

### A1 选单和扣次共用同一状态

- 选单快照每次从 `P07ActionLedger` 现读：敌人键、遭遇号、阶段（求饶 / 无遭遇按已结束）、对该敌已偷手数、本遭遇已偷与格数、已知空、余量与上限；页面种类、持牌、技能等账本没有的事实由调用方 ctx 给。`Mod30Choice.view / intent / check` 原样用这份快照
- 凭据 = Mod30 凭据 + 账本页版本 + 手序。提交顺序：账本 `done` 里已有同号 = 交原账本回第一次（上一遭遇的号 = stale）；不进账本的返回类动作同号回本层记下的第一次；再 `Mod30Choice.check`（动作、费用、概率、对象、遭遇、开关）+ 页版本 / 手序；再原账本 `why_not` 双复核；最后只由 `P07ActionLedger.request` 记一次实付，预设命中 / 失手照请求带来，本层不掷点、不走选单演练的扣次
- 不进账本的返回类动作：总开关关（旧版）的「退回」只记进本层 `outside`（`ledger: false`），账本不动，同号重发回第一次
- 总开关关走旧版（退回 / 开战 / 偷袭），旧版偷袭仍由账本扣 1；单关一项只拿掉那一行，其它行的原因、费用、概率一字不动，已偷事实不动；显示后关项 = 关闭原因拒，不改选别的
- 写入失败 = 原账本 `attempt`：旧状态不动、可同号重试

### A2 用同一趟复现

- 3/3 分路：未偷免费逃 0 扣留原点；偷袭扣 1 开战；偷中 3 → 2 选物、整理回页后溜走 2 → 1；偷失扣 1、只剩开战（证据第一节逐步账）
- 关偷取：已付的选物与整理照收尾，回页偷取不列；关逃跑：免费逃 / 溜走不列，仍可开战
- 留一手：实付前开的升级没有；免费逃不算实付；偷袭为首次实付后，下一次普通升级才有，选后 2/3 → 3/4，同号不再加；关留一手供选拿掉
- `Mod31Ledger.rest`：开 2 → 3；同号 `rest_seen`；满额给 0 不存；取消不动；关着休息照常不给回、本号记下，再开同号不补；两次读回后同号仍不补
- 旧价换敌拒 stale；零次（构造 0/3）偷取灰、硬交拒 `left` 不扣成负，免费逃照走；写入失败不动 → 两次读回后同号重试只扣 1 → 再发回第一次不多收；新号拿旧凭据拒 stale

### 阻断调用点

- 原选单演练自带扣次、原账本不读选单开关：选单页统一走 `Mod47Turn.intent / submit`（`Mod47Run.HOST_POINTS`；选单侧缺口见 `Mod30Choice.BLOCKED`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_47`（本支 `16839174e`） | 通过 26 项（MOD-30 不在：只拒不写） | 0 |
| 同上（配套副本：本支 + #1856 `a7f159cd4`） | 通过 73 项 | 0 |
| 同上 `-- test_mod_30`（配套副本） | 通过 57 项 | 0 |
| 同上 `-- test_mod_31` | 通过 66 项 | 0 |
| 同上 `-- test_p07_action_ledger` | 通过 1705 项、3 个套件 | 0 |
| 同上 `-- test_p07_action_choice`（配套副本另取 #1856 的两份选单测试，只跑不提交） | 通过 187 项、2 个套件 | 0 |
| 同上 `-- test_layering`（配套副本） | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_47_choice_ledger.gd`（配套副本） | 分路逐步账 + 开关对照 + 留一手 + 休息 + 拒单重试 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`16839174e` 独立工作树） | 通过 62435 项断言、446 个套件；退出码 1 只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；L2-13 选单演练自己的掷点与扣次不再用（本层只用其规则）；零次一行是构造余量；MOD-30 合流后本支单跑的 26 项自动变成 73 项

### 想请 Codex 定的四点

1. 「不进账本的返回类动作」本层只认总开关关时的旧版「退回」，记进本层 `outside`、同号回第一次 —— 范围照这样？
2. 账本求饶阶段与无遭遇在选单快照上一律按「已结束」，讨价（haggle）不经本选单 —— 照这样？
3. 凭据除 Mod30 的六项外再绑账本页版本与手序，选物 / 整理 / 丢弃之后旧凭据一律 stale —— 照这样？
4. 补次关着时休息结果 ok 但原因写关闭原因（disabled），给回 0 —— 沿用 MOD-31 的口径，可以？
