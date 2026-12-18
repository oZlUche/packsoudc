# MOD-58 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m58) · [接单流程](../../多线程接单方案.md) · [答复](../../acceptance.md#pack-fight)

## 认领

- 任务号与轮次：MOD-58 游走补层与假退必闪共用事件 · r1（三线第七次续单，MOD-57 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `fe9ca301`
- 认领时间：2026-12-17T22:59:42Z
- 基线 SHA：`3206884c99393f5352fce9d4d269011b2435600b`（#1902 MOD-54 记录提交；`core/run/mod_54/`、`core/run/mod_38/` 与原服务只读）
- 配套测试：#1859 `53e42e932` 的 MOD-31 + p07_action_ledger / _cards / _practice，#1885 `c160adfb2` 的 MOD-34 + p07_trial_dodge，按配测文件表只在临时副本取件，不提交
- 远端分支：`collab/mod-58-scurry-feint-r1`，草稿 PR 目标 `collab/mod-54-scurry-growth-r1`，候选勿合并
- 前卡：MOD-57（#1908）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-58-evidence/`；新增 `core/run/mod_58/`、`tests/**/test_mod_58_*`、`tools/mod_58_*` 与对应 UID
- 交件点：A1 背包用 Mod34FeintRules.ticket / fix 定方案，plan 传入 Mod54Growth.start 的 o，游走由 54 从真实账本读，逐事件只调 54.send（34 单跑对照），每次输出事件号、判定来源、取样次数、补层触发号、冷却、必闪余量、实损、实回，三键各自停用互不牵连；A2 三份游走 0 / 5 / 10 补到 4 层，T22 持续伤、三段同击、不可闪、单击插在 10 与 39 之间，假退只抵两次可闪攻击且不取样不扣层，阈值两侧、39 / 40 冷却、8 层截断、关假退对照、存读与重复事件不多计

## 交付

- 可测提交：`83916f240`（基线 #1902 `3206884c9`）
- 新增：`core/run/mod_58/` —— `Mod58Keys`（不新增键：`dodge.rat` 归 MOD-38，`card.*` 归 MOD-31，`action.feint` / `dodge.lean` 归 MOD-34；MOD-34 按文件路径取，不在时假退明确拒 `mod58:mod34_absent`）、`Mod58Config`（一份原始表与开发覆盖并排解析成 `Mod54Config` 与 MOD-34 两键）、`Mod58Fight`（`open` / `lean_held` / `held` / `offer` / `pick` / `skip` / `options` / `ticket` / `begin` / `send` / `end` / `contrast` / `facts`）、`Mod58Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_58_scurry_feint.gd`；工具 `tools/mod_58_scurry_feint.gd`；证据 `MOD-58-evidence/table.md`
- 配套文件不进本支：配套副本 = 本支 + #1859 `53e42e932` 的 `core/run/mod_31/`、`p07_action_ledger` / `_cards` / `_practice` 与 `test_mod_31_*`，#1885 `c160adfb2` 的 `core/run/mod_34/`、`p07_trial_dodge` 与 `test_mod_34_*`、`test_p07_trial_dodge`（均含 UID，临时工作树）。本支单跑 9 项（只核拒），配套副本 21 项
- MOD-54、MOD-38、MOD-34、L2-17、T22、T25 原件一行没改

### A1 只维护一份闪避状态

- 背包：升级、选牌、跳过原样交 `Mod54Growth`；方案 `options` / `ticket` 交 `Mod34FeintRules`，持有 = {01S4：主机给，借势：账本 `momentum` 份数}
- 开战（`begin`）：`Mod34FeintRules.fix` 定方案（关假退后的旧假退选择拒 `mod34:feint_off`，不吞成普通；借势键或持有变了拒 `mod34:stale`），方案里不带 `rat`，当 `o` 交 `Mod54Growth.start`——游走份数由 54 从账本读，旧方案不覆盖
- 战中（`send`）：逐事件只调 `Mod54Growth.send`；回执 = 事件号、方、判定来源、率、掷、取样次数、补层触发号、计数、冷却到、必闪余量、实损、实回、层数；同一事件重发 = 原服务重放，不入行、不多计
- `contrast`：同一方案把敌方事件单跑 `Mod34FeintRules.run`，与本层同号行比来源、取样、实损、实回、必闪余量，表中八组全部一致
- 三键各自停用：停假退仍可普通开战；停游走 3 份照持、不补层、固有 1 层；停借势必闪照旧、实回 0
- 开战即锁：到 `end(id)` 之前，升级、选牌、跳过、方案、另开一场均拒 `mod58:in_battle`；同号再开 = 原开局，不回满必闪

### A2 必闪不消耗概率层

- 三份游走、借势 1、起始 4/10：0 / 5（落空也计实付）/ 10 三次实付攻击后 1 → 4 层，冷却到 40
- T22 插在 10 与 39 之间：持续伤 A 不判定受 2，三段同击 B 必闪（一次）回 3，不可闪 C 受 4 不耗必闪，单击 D 必闪回 3；两次必闪均不取样、层数仍 4
- 必闪用完后 30 秒普通可闪击（20%）：掷 19 闪过、层减半到 2；掷 20 受 6、层留 4
- 冷却分界：第二波 39 起只计 45、50 两次（不补层）；40 起满三次在 50 补第 2 次（4 → 7，或 2 → 5）
- 8 层截断：轻步 2 起 3 层，10 秒后 6 层，30 秒掷 99 不闪，50 秒补 3 截到 8
- 关假退：B / D 按 20% 取样，掷 99 受 9 与 6，取样 2，与 MOD-34 单跑普通方案逐行一致
- 中途两次读回（借势坏值按关）、重发 B、同号开场后从 w10 重送：层数、补层次数、必闪、取样、实损、实回、计数与一口气打完相同；旧档无 `mod58` 键按默认

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_58`（本支 `83916f240`） | 通过 9 项（配套不在：只拒不写） | 0 |
| 同上 `-- test_mod_54 test_mod_38 test_layering`（本支） | 通过 54 项、3 个套件 | 0 |
| `-- test_mod_58 test_mod_54 test_mod_38 test_mod_31 test_mod_34 test_p07_trial_dodge test_layering`（配套副本） | 通过 228 项、7 个套件（本卡 21，T22 演练 39，其余 168 与配测表一致） | 0 |
| `godot --headless --path . --script res://tools/mod_58_scurry_feint.gd`（配套副本） | 合计八组 + 两张逐事件表 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`83916f240` 独立工作树） | 通过 62652 项断言、456 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；「MOD-34 不在而账本在」的组合没有另开副本（本支单跑只到账本不在）；01S4 持有由主机传入，本层不读信仰牌

### 想请 Codex 定的四点

1. 借势份数从账本 `momentum` 读、01S4 由主机给 —— 照这样？
2. 落空的实付攻击（5 秒）照 MOD-38 计入游走 —— 照这样？
3. 战斗锁以 `end(id)` 解开，锁内同号开战回原开局、另开一场拒 —— 可以？
4. MOD-34 单跑对照只比敌方事件（层数起点不同，不比率）—— 照这样？
