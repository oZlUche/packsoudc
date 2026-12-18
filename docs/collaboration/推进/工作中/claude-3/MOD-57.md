# MOD-57 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m57) · [接单流程](../../多线程接单方案.md) · [答复](../../acceptance.md#pack-fight)

## 认领

- 任务号与轮次：MOD-57 选单到真实偷取池的一次确认 · r1（三线第七次续单，MOD-56 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `087ae718`
- 认领时间：2026-12-17T22:49:26Z
- 基线 SHA：`04ae684188ac2c04e465be3ea5cc7e84ec42e173`（#1894 MOD-50 记录提交；`core/run/mod_50/`、`core/run/mod_42/`、`core/run/mod_39/` 与原服务只读）
- 配套测试：#1859 `53e42e932` 的 MOD-31 + p07_action_ledger / _cards / _practice，#1866 `3fd39e475` 的 MOD-28，#1856 `a7f159cd4` 的 MOD-30 + p07_action_choice / _practice，按配测文件表只在临时副本取件，不提交
- 远端分支：`collab/mod-57-choice-pool-r1`，草稿 PR 目标 `collab/mod-50-theft-ledger-r1`，候选勿合并
- 前卡：MOD-56（#1906）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-57-evidence/`；新增 `core/run/mod_57/`、`tests/**/test_mod_57_*`、`tools/mod_57_*` 与对应 UID
- 交件点：A1 用 Mod50Flow.quote 与本次遭遇事实构造 Mod30Choice 选单快照，intent / check 只验资格与选项，另绑存档、趟、敌、遭遇、手序、账本版本、报价戳、请求号；显示与确认以同一份 50 报价为准，只由 50.steal 判定付款，不调 30.submit / 47，不泄露种子与未揭实例；A2 E1 余 3 两份踩点首手取 13 留 12、关偷取后整理与拒单不扣、第二手 89 开踩点 90% 命中 / 关 70% 失手强制应战，补旧价、空池、同号重放、写失败、换敌、关后恢复

## 交付

- 可测提交：`196afb68c`（基线 #1894 `04ae68418`）
- 新增：`core/run/mod_57/` —— `Mod57Keys`（不新增键：`action.steal` 归 MOD-30，偷取三键归 MOD-42，供选八键归 MOD-31；MOD-30 与原选单 P07ActionChoice 按文件路径取，不在时选单操作拒 `mod57:mod30_absent`）、`Mod57Config`（一份原始表并排解析成 `Mod50Config` 与 MOD-30 配置；`steal_off` 在 MOD-30 不在时按原始值读：缺 = 开、false = disabled、非布尔 = invalid）、`Mod57Menu`（`open` / `snap` / `view` / `look` / `go` / `pick` / `tidied` / `battle_over` / `face` / `practice` / `facts`）、`Mod57Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_57_choice_pool.gd`；工具 `tools/mod_57_choice_pool.gd`；证据 `MOD-57-evidence/table.md`
- 配套文件不进本支：配套副本 = 本支 + #1856 `a7f159cd4` 的 `core/run/mod_30/`、`p07_action_choice`（本基线没有）与 `_practice`、`test_mod_30_*`，#1859 `53e42e932` 的 `core/run/mod_31/`、`p07_action_ledger` / `_cards` / `_practice` 与 `test_mod_31_*`，#1866 `3fd39e475` 的 `core/run/mod_28/` 与 `test_mod_28_*`（均含 UID，临时工作树）。本支单跑 11 项（只核拒），配套副本 39 项
- MOD-50、MOD-42、MOD-39、L2-13、L2-14、L2-15 原件一行没改；不调 `Mod30Choice.submit`、原演练或 MOD-47

### A1 玩家看到的就是实际报价

- 选单快照（`snap`）：账本与池的实况——阶段（none → done，ransom → forced）、余次 / 上限、该敌手数、本遭遇已偷与格数、已知空、踩点份数、洞察——加本次遭遇事实（kind、fight_why、has_skill 等，缺省按原选单默认）
- 整页（`view`）：`Mod30Choice.rows` 原样（关着的项不列），可选的偷取一行概率换成同一份 `Mod50Flow.quote`，附玩家可见的报价子集（手序、概率、基础率、余次、上限、眼力、洞察、有效踩点、预告档、是否有未选手）；不能选的一行不报率；不给种子、下一掷、池、实例、候选
- 方案（`look`）：`Mod30Choice.intent`（只作资格复核）+ 绑定 位置（存档@趟@敌@遭遇）、手序、账本版本、50 报价戳、请求号；偷取另带同一份 50 报价
- 确认（`go`）：同号已成交 → 首次回执（换敌 / 跨遭遇拒 `mod57:stale`）；方案请求号与确认号不同拒 `mod57:req_mismatch`；`Mod30Choice.check` 只验资格与选项（关 `action.steal` = disabled，敌 / 遭遇 / 阶段 / 手序变了 = stale）；位置、手序、账本版本变了拒 `mod57:stale` 带新方案；偷取只由 `Mod50Flow.steal` 判定付款一次（报价戳变了 50 拒 `mod50:stale`，本层附新方案）；迎战等不碰池的行动只交账本一次
- 已付之后的选物、整理照走 MOD-50，不看行动开关
- 无行动选单（`practice`）：原池照走，`action.steal` 关或坏值拒 `mod57:steal_off`，不扣

### A2 从首手走到整理

- E1 余 3、两份踩点、眼力与洞察开（第二手种子掷 89）：首手选单与方案同为 100%，确认命中付 1 余 2，候选 12 / 13；选物中偷取不可再开；关偷取后选 13 入包、12 留池，整理回页
- 回页关偷取：偷取不列、迎战照可选；发开着时的方案拒 disabled，不扣不掷；再开后同一方案照交，第二手仍掷 89（拒单没动随机流）
- 第二手：开踩点选单与方案 90%，掷 89 命中、余 1；关踩点 70%，掷 89 失手强制应战、余 1，只能应战（偷取、溜走拒），应战不扣
- 旧价：显示后关踩点 → 50 拒 `mod50:stale`，新方案报 70；请求号不符拒；同号重放首次回执（关键后不重算）；换敌后已成交号拒、E1 旧方案在 E2 由原选单复核拒 stale；E2 新方案第一手 100、余 1
- 空池：未探明时与有物同样显示 100%；确认只记已知空，不付不掷不留本层回执；之后偷取拒 empty，迎战照可选
- 写失败：确认与选物写失败两边回原状态；重试同一方案同一掷 89，只付一次
- 两次读回：账本、池、背包、两层回执、坏值键一致；读回后同号重放、选物照走；旧档无 `mod57` 键按默认

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_57`（本支 `196afb68c`） | 通过 11 项（配套不在：只拒不写） | 0 |
| 同上 `-- test_mod_50 test_mod_42 test_layering`（本支） | 通过 37 项、3 个套件 | 0 |
| `-- test_mod_57 test_mod_50 test_mod_42 test_mod_28 test_mod_30 test_mod_31 test_layering`（配套副本） | 通过 328 项、7 个套件（本卡 39，其余 289 与配测表一致） | 0 |
| `godot --headless --path . --script res://tools/mod_57_choice_pool.gd`（配套副本） | 三节表 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`196afb68c` 独立工作树） | 通过 63038 项断言、451 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；遭遇事实（kind 等）由主机传入，演练里只走 battle；换敌后的旧方案靠原选单复核拒，本层位置绑定作第二道

### 想请 Codex 定的四点

1. 不能选的偷取行不报率（模板率和下一手报价都不露）—— 照这样，还是保留原选单的灰色概率？
2. 已知空之前的空池与有物同样显示 100%，确认时才探明 —— 照这样？
3. 方案带请求号，确认号不同一律拒 `mod57:req_mismatch`（不按新号重发）—— 可以？
4. 无行动选单的演练在 MOD-30 不在时按原始值读 `action.steal`（缺 = 开）—— 照这样？
