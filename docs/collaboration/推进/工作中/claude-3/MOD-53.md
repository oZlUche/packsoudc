# MOD-53 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m53) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-53 乘机持牌到首次自主命中 · r1（三线，MOD-51 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `94c6a1a9`
- 认领时间：2026-12-17T22:09:39Z
- 基线 SHA：`cfe03022c8dbe707f82be82d9235b69b303eb80f`（#1874 MOD-41 记录提交；`core/run/mod_41/`、T26 演练与原服务只读）
- 配套测试：仅取 #1859 `53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b` 的 `core/run/mod_31/`、`tests/run/test_mod_31_*` 及 `core/run/faith/` 下 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice 脚本与随附 UID，只在临时副本配测，不提交；与 MOD-51 的行动凭据独立，不接 MOD-25，抢先只用 rush_ok
- 远端分支：`collab/mod-53-seize-hit-r1`，草稿 PR 目标 `collab/mod-41-wait-hit-r1`，候选勿合并
- 前卡：MOD-51（#1897）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-53-evidence/`；新增 `core/run/mod_53/`、`tests/**/test_mod_53_*`、`tools/mod_53_*` 与对应 UID
- 交件点：A1 Mod31Ledger.open_up / pick 走未持 → 一份 → 两份，P07ActionLedgerCards.copies 读 seize 显式交 Mod41Fight.fight 的 wait（含零份），card.seize 只管供选、combat.wait_hit 只管首次自主命中，两键四组合；A2 T26 一份普通 140 敌先动 +4、抢先 160 我先动 +8，零份与关效果 +0，两份与预览逐项一致，同号升级重发、预览后关拒旧选、开战前份数变化重取、已开战按原回执、换敌换场两轮存读

## 交付

- 可测提交：`c5abaa1c2`（基线 #1874 `cfe03022c`）
- 新增：`core/run/mod_53/` —— `Mod53Keys`（不新增键：`card.seize` 归 MOD-31，`combat.wait_hit` 归 MOD-41；账本、升级牌、MOD-31 按文件路径取，不在时操作拒 `mod53:mod31_absent`、不写、不伪造持牌）、`Mod53Config`（一份原始表并排解析成 `Mod41Config` 与 MOD-31 配置）、`Mod53Seize`（`open` / `copies` / `preview` / `offer` / `pick` / `fight_id` / `fight` / `facts`）、`Mod53Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_53_seize_hit.gd`；工具 `tools/mod_53_seize_hit.gd`；证据 `MOD-53-evidence/table.md`
- 配套文件不进本支：配套副本 = 本支 + #1859 `53e42e932` 的 `core/run/mod_31/`、`core/run/faith/p07_action_ledger{,_cards,_practice}.gd`、`tests/run/test_mod_31_ledger.gd`、`tests/run/test_p07_action_ledger*.gd` 及 UID（临时工作树）。本支单跑 11 项（只核拒），配套副本 23 项
- MOD-41、T26、L2-17 原件一行没改；与 MOD-51 的行动凭据无关，不接 MOD-25，抢先只收 `rush_ok`

### A1 份数显式交 MOD-41

- 升级：`offer` / `pick` 原样交 `Mod31Ledger.open_up / pick`。同号重开回原记录，同请求重发回原结果、不增份；`card.seize` 关着只挡新供选、选牌拒 `disabled`，已持不撤
- 开战：`fight` 在开战这一刻用 `P07ActionLedgerCards.copies(ledger, "seize")` 读份数，显式交 `Mod41Fight.fight` 的 `wait`，零份也交 0（不落到原服务的默认一份）；`combat.wait_hit` 只管首次自主命中加不加，关着有效份数 0，供选与预览照原
- 开战号 `m53:存档:趟:敌:场:请求号`：同号按首次回执（之后再升级、关效果都不重算）；开战前份数变了，新的一场按新份数；换敌、换场是新的一场
- 两键四组合 × 零 / 一 / 两份 × 普通 / 抢先全测（证据第二节）：只有关效果改首击，关供选不改

### A2 T26 与原牌预览逐项一致

- 一份：普通偷袭敌余 140、敌先动 +4；抢先敌余 160、我先动 +8。零份与关效果 +0；两份普通 +8、抢先 +16
- 原牌预览 `now / then`（敌已出手 / 敌未出手）在零 → 一、一 → 二两次升级上与实际首击逐项一致：[0, 0] → [4, 8] → [8, 16]
- 只算首次自主命中：偷袭行、追加（e1）、反击（c1）不算；首击落空后 4.5 s 再中 +4；敌出手被闪也算敌已出手（+4）；同刻两序 +4 / +8；首击事件重送两次只发一次
- 预览后关乘机旧选拒、改选轻步照收（乘机仍一份）；同号升级重发不增份；换敌、换场各算一次；两轮存读（账本原文、MOD-31 与 MOD-41 记录、坏值键）一致，读回后同号重放、新一场按坏值关效果 +0

### 阻断调用点

- `Mod41Fight.fight` 在宿主不给 `wait` 时按一份：开战宿主改为经 `Mod53Seize.fight` 交实持份数（含 0）（`Mod53Seize.BLOCKED`、`Mod53Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_53`（本支 `c5abaa1c2`） | 通过 11 项（配套不在：只拒不写） | 0 |
| 同上（配套副本：本支 + #1859 `53e42e932`） | 通过 23 项 | 0 |
| 同上 `-- test_mod_41` | 通过 31 项 | 0 |
| 同上 `-- test_mod_31`（配套副本） | 通过 66 项 | 0 |
| 同上 `-- test_p07_action_ledger`（配套副本，只跑不提交） | 通过 109 项、2 个套件 | 0 |
| 同上 `-- test_p07_trial_initiative` | 通过 358 项、2 个套件 | 0 |
| 同上 `-- test_p07_andreus_combos` | 通过 1121 项、5 个套件 | 0 |
| 同上 `-- test_layering`（配套副本） | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_53_seize_hit.gd`（配套副本） | 四节表 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`c5abaa1c2` 独立工作树） | 通过 62485 项断言、456 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；三份以上（乘机无上限，原牌按每份 +4 / +8 线性，只测到两份）

### 想请 Codex 定的四点

1. 敌出手被闪（dodged）照原服务算「敌已出手」，首击 +4 —— 照这样？
2. 已开战同号按首次回执，之后升级或关效果都不重算 —— 可以？
3. 开战号含敌与场，换敌、换场即使请求号相同也是新的一场 —— 可以？
4. 乘机没有份数上限（升级里一直供选）—— 照原牌，不另设？
