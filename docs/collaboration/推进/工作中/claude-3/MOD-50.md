# MOD-50 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m50) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-50 实际偷取结果与共享账本一次入账 · r1（三线，MOD-49 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `5d4d974e`
- 认领时间：2026-12-17T21:39:20Z
- 基线 SHA：`96c412855447e6ee83fbbc310f0910932584e7c1`（#1876 MOD-42 记录提交，MOD-39 已在起点；`core/run/mod_42/`、`core/run/mod_39/` 与偷取原件只读）
- 配套测试：仅取 #1859 `53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b` 的 `core/run/mod_31/`、`tests/run/test_mod_31_*`、`core/run/faith/p07_action_ledger*.gd`，及 #1866 `3fd39e475b9a1c72592ef3c0443328251bf9a266` 的 `core/run/mod_28/`、`tests/run/test_mod_28_*` 与随附 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-50-theft-ledger-r1`，草稿 PR 目标 `collab/mod-42-theft-turn-r1`，候选勿合并
- 前卡：MOD-49（#1891）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-50-evidence/`；新增 `core/run/mod_50/`、`tests/**/test_mod_50_*`、`tools/mod_50_*` 与对应 UID
- 交件点：A1 Mod31Ledger 供选与 case_count 给踩点份数，报价以账本余次为准并绑定存档 / 趟 / 敌 / 遭遇 / 手序 / 版本 / 请求，隔离副本调 Mod42Turn.steal，按实际命中 / 失手 / 空池交 P07ActionLedger.request 一次，写失败两边回原状；A2 E1 余 3 两手（89 掷，开加成 90% 命中 / 关 70% 失手），选物整理按实例同步

## 交付

- 可测提交：`4fd312199`（基线 #1876 `96c412855`）
- 新增：`core/run/mod_50/` —— `Mod50Keys`（不新增键：偷取三键归 MOD-42，供选八键归 MOD-31；共享账本 `P07ActionLedger` 与升级牌、`Mod31Ledger` / `Mod31Config`、MOD-28 一律按文件路径取，任一不在时操作拒 `mod50:companion_absent`、不写）、`Mod50Config`（一份原始表并排解析成 `Mod42Config` 与 MOD-31 配置）、`Mod50Flow`（`open` / `view` / `quote` / `steal` / `pick` / `tidied` / `act` / `battle_over` / `face` / `facts`）、`Mod50Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_50_theft_ledger.gd`；工具 `tools/mod_50_theft_ledger.gd`；证据 `MOD-50-evidence/table.md`
- 配套文件不进本支：配套副本 = 本支 + #1859 `53e42e932` 的 `core/run/mod_31/`、`core/run/faith/p07_action_ledger{,_cards,_practice}.gd`、`tests/run/test_mod_31_ledger.gd`、`tests/run/test_p07_action_ledger*.gd` + #1866 `3fd39e475` 的 `core/run/mod_28/`、`tests/run/test_mod_28_theft.gd` 及 UID（临时工作树）。本支单跑 14 项（只核拒），配套副本 46 项
- MOD-42、MOD-39、偷取原件、账本原件一行没改

### A1 一次判定，一笔支出

- 份数：升级供选与选牌走 `Mod31Ledger.open_up / pick`（关着的牌只停供选、选牌拒 `disabled`），踩点份数每次报价前取 `P07ActionLedgerCards.case_count`，已持份数之后关供选也照算
- 报价：在 MOD-42 报价上把余量换成账本余次，另带账本敌、遭遇、手序、版本、`why_not`、阶段与上限；请求号 `m50:存档:趟:m42 请求号`；戳 = 存档、趟、账本敌、遭遇、手序、版本、请求号 + MOD-42 戳。不露种子、下一掷、未揭物
- 确认顺序：同号已判定（本层回执）→ 同遭遇同敌按首次回执重放、不调服务，换敌或跨遭遇拒 `mod50:stale` → 戳不符拒 `mod50:stale`（附新价）→ 账本 `why_not`（`busy` / `left` / `forced` / `empty` 等原因原样）→ 账本手序与池手序不一致拒 `mod50:hand_mismatch` → 在副本上调 `Mod42Turn.steal` 一次（判定只在这里）
- 入账：空池 → 账本 `request(empty)` 只记已知空，不花次数，池也记已知空；命中 / 失手 → 账本 `request(input = hit / miss)` 一次（账本不再掷）。核对池 `pay` = 账本 `cost`、池余量 = 账本余量、结果（命中 → `pick`，失手 → `forced`）后两边一起换上，不符拒 `mod50:split`、两边不动。池里的 `left` 只是同一笔支出的镜像，不再从实扣后的余额扣第二次
- 写失败（`write_ok = false`）：经 `P07ActionLedger.attempt` 回 `write`，账本、池、回执、背包都回原状态；同一报价重试得同一掷、只付一次。选物写失败同样两边不动
- 选物：`Mod42Turn.pick` 按首次回执的批次与实例号拿一件（另一件留池）+ 账本 `took`（选物 → 整理），两边都成才换；`tidied` 回页面

### A2 从抽取到整理

- E1 余 3、持眼力、有洞察、两份踩点：首手 100%（掷 21）付 1 余 2，候选 #13 / #12；按实例拿 #13，#12 留池，账本 pick → tidy → back
- 第二手掷 89：踩点开 90% 命中，余 1，候选 #11 / #12；踩点关 70% 失手，余 1，账本转 `forced`，只能应战（不扣），脱身拒 `forced`
- 关供选（`card.case_mark`）不撤持牌：之后报价仍 2 份、90%、戳不变；开局就关 = 选牌拒、份数 0。关预告：首手候选、掷、付、余量同全开。已付后关眼力：仍按首次回执选第二件
- 旧价（报价后关踩点）拒、附新价 70；账本版本变、换存档拒；跨敌重发（失手 → 应战 → 战胜 → 换 E2 后发 E1 第二手旧单）拒；选物中再取拒 `busy`；零余量报价标 `left`、确认拒；空池不付、账本与池都记已知空，再来账本先拒
- 两轮读回：账本（原文）、池（`Mod42Run`）、回执、背包、键（含坏值）一致；读回后同号重放、按首次回执选物
- 每手池、候选、背包、账本、随机状态（种子与手序）差异见证据第一节；开关与边界见第二节

### 阻断调用点

- 取物宿主现在分别调 `Mod42Turn.steal` 与 `P07ActionLedger.request`，后者要宿主传入命中结果：改为只调 `Mod50Flow.steal`；`Mod42Turn.fresh` 只收一次份数，宿主报价前要重读 `case_count`（`Mod50Flow.BLOCKED`、`Mod50Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_50`（本支 `4fd312199`） | 通过 14 项（配套不在：只拒不写） | 0 |
| 同上（配套副本：本支 + #1859 `53e42e932` + #1866 `3fd39e475`） | 通过 46 项 | 0 |
| 同上 `-- test_mod_42`（配套副本） | 通过 53 项 | 0 |
| 同上 `-- test_mod_39` | 通过 64 项 | 0 |
| 同上 `-- test_mod_31`（配套副本） | 通过 66 项 | 0 |
| 同上 `-- test_mod_28`（配套副本） | 通过 55 项 | 0 |
| 同上 `-- test_p07_action_ledger`（配套副本，只跑不提交） | 通过 109 项、2 个套件 | 0 |
| 同上 `-- test_p07_theft_pool` | 通过 1322 项、3 个套件 | 0 |
| 同上 `-- test_p07_trial_casework` | 通过 978 项、3 个套件 | 0 |
| 同上 `-- test_layering`（配套副本） | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_50_theft_ledger.gd`（配套副本） | 两路逐手 + 边界表 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字（「佯」改「假退」后） | — |
| `bash tools/test.sh`（快速层，`4fd312199` 独立工作树） | 通过 63027 项断言、450 个套件；退出码 1 只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；零余量用读档改余次构造（第三手前余次在别处用尽）；账本按 `request` 记的 `item` 是 MOD-42 请求号，实际实例号记在本层背包（账本 `took` 不收实例）

### 想请 Codex 定的四点

1. 账本 `request` 的 `item` 填 MOD-42 请求号、实例号只进本层背包 —— 可以，还是要等选物时补记到账本？
2. 同号已判定按本层回执重放、不再调两边服务 —— 可以，还是要求两边各自也走一次重放？
3. 账本手序与池手序不一致时拒 `mod50:hand_mismatch`（正常流程不会出现）—— 照这样？
4. 空池：账本与池都记已知空，再来账本先拒 `empty` 不调池 —— 照这样？
