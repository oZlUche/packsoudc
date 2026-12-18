# MOD-56 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m56) · [接单流程](../../多线程接单方案.md) · [答复](../../acceptance.md#pack-fight)

## 认领

- 任务号与轮次：MOD-56 偷袭与迎战按实际乘机份数开战 · r1（三线第七次续单首单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `2a0e21fd`
- 认领时间：2026-12-17T22:36:35Z
- 基线 SHA：`a20a83a97859ef8150dcd8ca123f076beee5d0da`（#1897 MOD-51 记录提交；`core/run/mod_51/`、`core/run/mod_41/` 与原服务只读）
- 配套测试：#1856 `a7f159cd4` 的 MOD-30 + p07_action_choice_practice，#1859 `53e42e932` 的 MOD-31 + p07_action_ledger / _cards / _practice，#1900 `b385c2639` 的 MOD-53，按配测文件表只在临时副本取件，不提交
- 远端分支：`collab/mod-56-ambush-seize-r1`，草稿 PR 目标 `collab/mod-51-ambush-start-r1`，候选勿合并
- 允许写入范围：本文件与同级 `MOD-56-evidence/`；新增 `core/run/mod_56/`、`tests/**/test_mod_56_*`、`tools/mod_56_*` 与对应 UID
- 交件点：A1 背包用 Mod53Seize.offer / pick 取真实牌，同档同趟 copies 显式交 Mod51Start.go 的 q.wait（含零份），只由 51 扣行动并开战一次，53.fight 仅对照，缺 53 或账本不虚构一份；A2 action.ambush × card.seize × combat.wait_hit 八组合，零 / 一 / 两份普通偷袭与抢先数值，迎战满血，拒旧单、重发、换敌、首击落空不提前耗乘机

## 交付

- 可测提交：`6ee556cb6`（基线 #1897 `a20a83a97`）
- 新增：`core/run/mod_56/` —— `Mod56Keys`（不新增键：`action.ambush` 归 MOD-30，`card.seize` 归 MOD-31，`combat.wait_hit` 归 MOD-41；MOD-53 及其账本、MOD-31 按文件路径取，`has53()` 不成立时背包拒 `mod56:mod53_absent`）、`Mod56Config`（一份原始表并排解析成 `Mod51Config` 与 MOD-53 配置，三键互不牵连）、`Mod56Start`（`open` / `held` / `offer` / `pick` / `look` / `go` / `end` / `facts`）、`Mod56Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_56_ambush_seize.gd`；工具 `tools/mod_56_ambush_seize.gd`；证据 `MOD-56-evidence/table.md`
- 配套文件不进本支：配套副本 = 本支 + #1856 `a7f159cd4` 的 `core/run/mod_30/`、`p07_action_choice_practice` 与 `test_mod_30_*`，#1859 `53e42e932` 的 `core/run/mod_31/`、`p07_action_ledger` / `_cards` / `_practice` 与 `test_mod_31_*`、`test_p07_action_ledger`，#1900 `b385c2639` 的 `core/run/mod_53/` 与 `test_mod_53_*`（均含 UID，临时工作树）。本支单跑 11 项（只核拒），配套副本 40 项
- MOD-51、MOD-53、MOD-41、T26、L2-13、L2-14 原件一行没改

### A1 背包取真实牌，份数显式交 51

- 背包：`Mod56Start.offer` / `pick` 原样交 `Mod53Seize.offer` / `pick`（经 MOD-31 与共享账本）；关 `card.seize` 只挡新牌，已持不撤
- 显示：`look` = `Mod51Start.look` + 这一刻账本里的份数 `held`、来源 `src`（ledger / absent）、方案 `plan`（想抢先而 `rush_ok` 不成立 = 普通）、有效份数 `eff`
- 确认：`go` 在确认这一刻重读份数；与显示时不同（换牌）或已展示抢先而资格已失 → 拒 `mod56:stale`，回执带新方案 `fresh`，不扣不开战。否则把份数显式交 `Mod51Start.go` 的 `q.wait`（零份也交 0），由 51 扣一次行动、开一次战
- 禁止外部自报：`q` 里带 `wait` → 拒 `mod56:self_report`
- `Mod53Seize.fight` 只作独立对照（一份账本副本、不入账），回执 `contrast.same` 标逐事件、首击、敌余是否一致；八组合与四个场景全部一致
- 抢先只读 `rush_ok`，不接 MOD-25 返修
- 账本不在：份数 0、来源 absent，背包拒，偷袭与迎战照开但显式 0 份，不虚构一份；无对照

### A2 三键八组合与锁定

- 偷袭：零份无加成；一份普通敌余 140、敌先、+4，抢先 160、我先、+8；两份 +8 / +16；关 `combat.wait_hit` 一律 +0；关 `card.seize` 不影响已持份数；关 `action.ambush` 显示不列、旧方案确认拒 `disabled`，不扣不开战（见表一 72 行）
- 迎战：付 0、余 3、敌 200 满血、敌先动，份数照实持，关偷袭不挡迎战，不进 MOD-41 记录
- 首击落空、追加、持续伤、闪过敌击：首次自主命中之前的自主出手乘机全为 0；敌已出手被闪仍算出手，一份 +4、两份 +8
- 开战即锁：自确认起到 `end(req)` 前，供选、选牌、新行动、另开一场均拒 `mod56:in_battle`，账本不动；回到背包后升级照开
- 同号重发：首次回执（不读账本、不扣、不开战），之后关键、拿第二份、两次读回都不重算；换敌拒 `mod56:stale`，跨遭遇由 51 拒 `mod51:stale`；余量零硬发拒、不锁
- 两次读回：账本、演练、开战回执、战斗锁、坏值键（`combat.wait_hit = "yes"` 按关）一致；旧档无 `mod56` 键按默认

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_56`（本支 `6ee556cb6`） | 通过 11 项（配套不在：只拒不写） | 0 |
| 同上 `-- test_mod_51 test_mod_41 test_layering`（本支） | 通过 52 项、3 个套件 | 0 |
| `-- test_mod_56 test_mod_51 test_mod_53 test_mod_41 test_mod_30 test_mod_31 test_p07_action_ledger test_p07_action_choice test_layering`（配套副本） | 通过 438 项、9 个套件（本卡 40） | 0 |
| `godot --headless --path . --script res://tools/mod_56_ambush_seize.gd`（配套副本） | 三节表 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`6ee556cb6` 独立工作树） | 通过 62494 项断言、457 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；账本不在用状态里去掉 MOD-53 一段模拟（另开无 53 副本未做）；换敌用演练状态构造（演练只有一个敌人）；战斗由 MOD-41 一次算完，「战中」以确认到 `end` 之间为界

### 想请 Codex 定的四点

1. 账本不在时偷袭照开、显式 0 份（不拒）—— 照这样，还是偷袭也该停？
2. 战斗锁以 `end(req)` 解开，锁内同号重发回首次回执、别的请求一律拒 —— 可以？
3. 确认时份数与显示不同一律拒并给新方案（份数变多变少都拒）—— 照这样？
4. 显示时无抢先资格按普通提交，确认时资格恢复也不改成抢先 —— 照这样？
