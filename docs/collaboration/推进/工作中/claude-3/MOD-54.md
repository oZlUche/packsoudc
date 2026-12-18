# MOD-54 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m54) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-54 游走升级到实付攻击补层 · r1（三线，MOD-53 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `92edee13`
- 认领时间：2026-12-17T22:18:10Z
- 基线 SHA：`5fc352eb89f1626a12950f85e756b8bfdae18abd`（#1892 MOD-38 提交；`core/run/mod_38/`、T25 演练、L2-17 闪避与宿主只读）
- 配套测试：仅取 #1859 `53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b` 的 `core/run/mod_31/`、`tests/run/test_mod_31_*` 及 `core/run/faith/` 下 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice 脚本与随附 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-54-scurry-growth-r1`，草稿 PR 目标 `collab/mod-38-rat-restack-r1`，候选勿合并
- 前卡：MOD-53（#1900）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-54-evidence/`；新增 `core/run/mod_54/`、`tests/**/test_mod_54_*`、`tools/mod_54_*` 与对应 UID
- 交件点：A1 逐次从普通升级拿 scurry，P07ActionLedgerCards.copies 交 Mod38RatRules.start 的 rat，零至三份与封顶后不再供选，card.scurry 关不撤已持，dodge.rat 关只停计数补层，过期选项、同号重发、取消改选核升级余量；有效开关改变才调 retune；A2 T25 三份 0 / 5 / 10 补到 4 层、39 / 40 冷却分界，立即与等 0.1 秒在 51 的实损、触发号与取样，两轮读档、下一场开关与重送不多记攻击

## 交付

- 可测提交：`5820704d0`（基线 #1892 `5fc352eb8`）
- 新增：`core/run/mod_54/` —— `Mod54Keys`（不新增键：`card.scurry` 归 MOD-31，`dodge.rat` 归 MOD-38；账本、升级牌、MOD-31 按文件路径取，不在时操作拒 `mod54:mod31_absent`、不写、不伪造升级）、`Mod54Config`（`dodge.rat` 按 `Mod38RatKeys.resolve`，坏值只停本项、开发覆盖只收紧；MOD-31 配置并排）、`Mod54Growth`（`open` / `copies` / `preview` / `offer` / `pick` / `skip` / `start` / `send` / `retune` / `fight_facts` / `facts`）、`Mod54Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_54_scurry_growth.gd`；工具 `tools/mod_54_scurry_growth.gd`；证据 `MOD-54-evidence/table.md`
- 配套文件不进本支：配套副本 = 本支 + #1859 `53e42e932` 的 `core/run/mod_31/`、`core/run/faith/p07_action_ledger{,_cards,_practice}.gd`、`tests/run/test_mod_31_ledger.gd`、`tests/run/test_p07_action_ledger*.gd` 及 UID（临时工作树）。本支单跑 11 项（只核拒），配套副本 30 项
- MOD-38、T25、L2-17 原件与宿主一行没改

### A1 逐次升级与份数交 MOD-38

- 升级：`offer` / `pick` / `skip` 原样交 `Mod31Ledger`。零 → 一 → 二 → 三份逐次，还可再选 2 / 1 / 0；三份后原服务不再供选。两份时连开两次升级都供游走，先在一次里拿满，另一次的旧供选拒 `gone`（份数仍 3），同一升级改选轻步照收；同号重发回原结果不增份；取消（跳过）什么也不拿，余量照旧
- `card.scurry` 关：新升级不列、选牌拒 `disabled`，已持不撤，补层效果照算
- 开战：`start` 在开战时用 `P07ActionLedgerCards.copies(ledger, "scurry")` 读份数，交 `Mod38RatRules.start` 的 `rat`（零份也交 0）；`dodge.rat` 关只停计数、补层、冷却，持牌照列，固有一层与普通闪避（5%）照常
- 战中：`send` 原样交 `Mod38RatRules.send`；同一回执重送由原服务重放，不多记攻击
- 开发演练改有效开关：`retune` 只在 `dodge.rat` 有效值真变了时调 `Mod38RatRules.retune`（从下一事件起，清计数、留层与冷却、不补记）；相同值、改别的键不调用，不重复清计数。坏值算关（只停本项）

### A2 T25 三份两路

- 0 / 5（落空实付）/ 10（三段一击）：第三击触发 1，1 → 4 层，冷却到 40；15 敌 20% 掷 0 闪过，余 2 层
- 39 在冷却内不计，40 计；只有等 0.1 秒的路线在 50 补层（触发号 2，2 → 5，冷却到 80）
- 51 取样：立即出手 10% 掷 20 命中，实损 6；等 0.1 秒 25% 掷 20 闪过，实损 0；两路末态都是 2 层，靠触发号（`w10#1` 对 `w10#1, w50#2`）与实损分开；与 MOD-38 直接给三份逐项一致
- 第三击重送、两轮读档后续送完、读档后重送旧攻击、下一场按新开关重开：都不多记攻击（下一场自己的计数从 0 起）
- 零至三份 × 三种配置的首波见证据第二节，两路逐事件见第三节

### 阻断调用点

- `Mod38RatRules.start` 的 `rat` 由宿主传入：开战宿主改为经 `Mod54Growth.start` 读实持份数（含 0）（`Mod54Growth.BLOCKED`、`Mod54Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_54`（本支 `5820704d0`） | 通过 11 项（配套不在：只拒不写） | 0 |
| 同上（配套副本：本支 + #1859 `53e42e932`） | 通过 30 项 | 0 |
| 同上 `-- test_mod_38` | 通过 31 项 | 0 |
| 同上 `-- test_p07_trial_restack` | 通过 536 项、2 个套件 | 0 |
| 同上 `-- test_mod_31`（配套副本） | 通过 66 项 | 0 |
| 同上 `-- test_p07_action_ledger`（配套副本，只跑不提交） | 通过 109 项、2 个套件 | 0 |
| 同上 `-- test_p07_andreus_combos` | 通过 1121 项、5 个套件 | 0 |
| 同上 `-- test_layering`（配套副本） | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_54_scurry_growth.gd`（配套副本） | 四节表 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`5820704d0` 独立工作树） | 通过 62643 项断言、455 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；三份后原牌预览的「还可再选」显示 -1（原服务原样，供选里已没有游走）

### 想请 Codex 定的四点

1. 取消改选按原服务的「跳过」处理（不拿、余量照旧），同一升级不能撤回已选 —— 照这样？
2. 坏值的 `dodge.rat` 算关，战中改成坏值算一次有效改变、调 retune —— 可以？
3. 同一开战号再 `start` 回原开局（不重读份数）—— 可以？
4. 三份后预览「还可再选 -1」是原服务读数，本层不改 —— 由一线接入时处理文案？
