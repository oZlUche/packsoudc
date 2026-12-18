# MOD-42 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m42) · [39～41 答复](../../acceptance.md#paired-actions) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-42 偷取报价与选物共用一次提交 · r1（三线，MOD-41 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `796f205d`
- 认领时间：2026-12-17T20:08:20Z
- 基线 SHA：`fe7226cc5f62007b670f40ad42ba29f922e20c48`（#1872 MOD-39 记录提交；`core/run/mod_39/` 与原池只读）
- 配套测试：仅取 #1866 `db9e056489175fbc2e6da038992da3ed732339ab` 的 `core/run/mod_28/`、`tests/run/test_mod_28_*` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-42-theft-turn-r1`，草稿 PR 目标 `collab/mod-39-case-bonus-r1`，候选勿合并
- 前卡：MOD-41（#1874）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-42-evidence/`；新增 `core/run/mod_42/`、`tests/**/test_mod_42_*`、`tools/mod_42_*` 与对应 UID
- 交件点：A1 同一份报价（Mod39Steal 份数与概率 + Mod28TheftRules 预告与选件资格，一次 request、一次扣余量，选物只用首次回执）；A2 E1 余量 3 首手到第三手、三键八组合、掷 89 对照、旧单拒绝、空池 / 同名异件 / 失手 / 重发表

## 交付

- 可测提交：`d1dbc2ed2`（基线 #1872 `fe7226cc5`）
- 新增：`core/run/mod_42/` —— `Mod42Keys`（不新增键：`theft.eye_choice` / `theft.mark_preview` 归 MOD-28，`steal.case_bonus` 归 MOD-39；MOD-28 按文件路径取，不在时原因 `mod42:mod28_absent`）、`Mod42Config`（眼力、预告按 `Mod28TheftKeys.resolve`，踩点按 `Mod39Config`；原始配置原样存）、`Mod42Turn`（`quote` / `steal` / `resend` / `pick` / `face` / `facts`）、`Mod42Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_42_theft_turn.gd`；工具 `tools/mod_42_theft_turn.gd`；证据 `MOD-42-evidence/table.md`
- MOD-28 文件不进本支：配套副本 = 本支 + #1866 `db9e05648` 的 `core/run/mod_28/`、`tests/run/test_mod_28_theft.gd` 及 UID（临时工作树，不提交）。本支单独跑时测试只核「不在 → 只拒不写」（11 项），配套副本跑全部（53 项）
- 原池、按手偷取、T27 试摆、MOD-39、MOD-28 一行没改

### A1 同一份报价

- 报价 = MOD-39 的成功率（`Mod39Steal.case_of` 有效份数，`H.pct`）+ MOD-28 的 `ticket`（有效眼力、池版本）与 `mark_look`（预告）；给敌人、遭遇、批次、手序、版本、余量、洞察、持有与有效眼力、给几件、持有与有效份数、各自停用原因、请求号、戳；不含未揭物、下一掷、种子
- 戳 = 面对的敌人 @ 敌人键 @ 批次 @ 遭遇 @ 手序 @ 池版本 @ 余量 @ 洞察 @ 有效眼力 @ 有效份数。预告不进戳：只关预告的旧单照常成交，抽取、掷点、扣费都相同
- 确认：戳不同 = 拒 `mod42:stale`，不掷、不扣、状态不变，附新报价；相同 = 把一手 `{req, enc, hand, left, eye, case, insight}` 交给 `Mod39Steal.send` → 原 `P07TheftPoolHand.request` 一次，按实际 `pay` 扣一次余量，本层记一条回执（含 q）
- 不再走 `Mod39Steal.steal`（它固定 eye = false）或 `Mod28TheftRules.submit`，没有第二次提交
- 已判定的同号：同敌同遭遇按首次回执重放（原 request 的快照），不看开关、不扣；换敌或跨遭遇拿旧号拒 `mod42:stale`
- 选物：只按本层回执里的批次与实例号走 `Mod28TheftRules.pick`（敌人、遭遇也核）；三键全关后同一手仍可选原件

### A2 从首手到第三手

- E1 原批次（种子 20261222），余量 3，持眼力、有洞察、踩点两份、暗记一处。八组合首件都是 `salve #13`；首手 100%，眼力开给两件、关给一件，预告开给「一格」、关为「没有预告」（内部 `mod28:mark_off`），成功率不随眼力或预告变
- 第二手开踩点 90%、关 70%；成功取完后第三手都是 40%（此种子第三手失手），每手扣 1，余量 3 → 0，已取 2 件；余量用完再偷 = `left` 不扣
- 第二手掷 89（种子 20261254）：开踩点 90% 成、关 70% 失手，两路都只扣 1、余量 1、本层两条回执；眼力开给两件、关给一件
- 旧单：关踩点、关眼力、不再持眼力、余量变、换 E2 再回 E1、换批都拒，扣 0、状态不变；只关预告与不变的旧单都成交（掷 8、扣 1）
- 空池不付不掷不记回执、记已知无货；同名异件（短剑 #11 / #12）按实例号，未给的拒 `not_offered`；失手扣 1、选物拒 `missed`；换敌后选 E1 旧手拒；两次读回池、余量、回执、三键（含坏值）一致，读回后重发原回执不扣、按首次回执选物；旧档无 `mod42` = 三键默认
- 一次操作的实际调用与前后账见证据表第四节（余量、池版本、剩余池、已取逐步列）

### 阻断调用点

- `Mod39Steal.steal` 固定 eye = false、`Mod28TheftRules.submit` 自己再走一次 request：宿主每手只调 `Mod42Turn.steal`（`Mod42Turn.BLOCKED`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_42`（本支 `d1dbc2ed2`） | 通过 11 项（MOD-28 不在：只拒不写） | 0 |
| 同上（配套副本：本支 + #1866 `db9e05648` 的 mod_28） | 通过 53 项 | 0 |
| 同上 `-- test_mod_28`（配套副本） | 通过 55 项 | 0 |
| 同上 `-- test_mod_39` | 通过 64 项 | 0 |
| 同上 `-- test_p07_theft_pool` | 通过 1322 项、3 个套件 | 0 |
| 同上 `-- test_p07_trial_casework` | 通过 978 项、3 个套件 | 0 |
| 同上 `-- test_layering`（本支与配套副本） | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_42_theft_turn.gd`（配套副本） | 八组合 + 掷 89 + 旧单 + 十一步前后账 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`d1dbc2ed2` 独立工作树） | 通过 63013 项断言、449 个套件；退出码 1 只来自基线（3 条 `bake.gd` 整除警告 + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面文字（「没有预告」由接入方按原因码显示）；MOD-28 合流后本支单跑的 11 项会自动变成 53 项

### 想请 Codex 定的四点

1. 预告不进戳：报价后只关预告，旧单照常成交（抽取、扣费不变）—— 照这样？
2. 本支不带 MOD-28，按路径取、不在时只拒不写；测试分两档（11 / 53）—— 这样交可以？
3. 已判定的同号重放只认同敌同遭遇；换敌回来拿旧号一律拒 —— 照这样？
4. 本层回执记有效眼力、给几件、持有与有效份数、预告档位；选物只认本层回执的批次 —— 够用？
