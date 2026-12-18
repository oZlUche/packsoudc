# MOD-44 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m44) · [35～37 答复](../../acceptance.md#chaos-risk-soup-tray) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-44 脱身失败到求饶结账 · r1（三线，MOD-43 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `fa4c2620`
- 认领时间：2026-12-17T20:36:03Z
- 基线 SHA：`cdf139fd32e9d68f893ddb76be947d8ba07859b9`（#1870 MOD-37 记录提交；`core/run/mod_37/` 与 T20 试摆只读）
- 配套测试：仅取 #1858 `2286f891e9da77abf2ca394e71b2fe79528f35bc` 的 `core/run/mod_26/`、`tests/run/test_mod_26_*` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-44-escape-ransom-r1`，草稿 PR 目标 `collab/mod-37-ransom-tray-r1`，候选勿合并
- 前卡：MOD-43（#1879）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-44-evidence/`；新增 `core/run/mod_44/`、`tests/**/test_mod_44_*`、`tools/mod_44_*` 与对应 UID
- 交件点：A1 P07EscapeOddsPractice 真实阶段经 Mod26ChaosHost 取唯一结果，成功离开不进求饶，失败进战斗、原服务判负后才建一次求饶账；A2 同一遭遇接 Mod37Tray.look / deal，趁乱 / 谈判 / 讨价八组合，84 / 85 对比，构造对照 100 / 40 / 1 / 只交 A，只成交一次

## 交付

- 可测提交：`a217d4e6a`（基线 #1870 `cdf139fd3`）
- 新增：`core/run/mod_44/` —— `Mod44Keys`（不新增键：`encounter.chaos_escape` 归 MOD-26，`ransom.neg` / `ransom.haggle` 归 MOD-37；MOD-26 按文件路径取，不在时原因 `mod44:mod26_absent`）、`Mod44Config`、`Mod44Flow`（`escape_look` / `escape` / `settle` / `miss` / `lose` / `win` / `look` / `deal` / `facts` / `seed_for`）、`Mod44Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_44_escape_ransom.gd`；工具 `tools/mod_44_escape_ransom.gd`；证据 `MOD-44-evidence/table.md`
- MOD-26 文件不进本支：配套副本 = 本支 + #1858 `2286f891e` 的 `core/run/mod_26/`、`tests/run/test_mod_26_chaos.gd` 及 UID（临时工作树，不提交）。本支单跑 10 项（不在 → 只拒不写），配套副本 42 项
- 原演练、T20 试摆、MOD-37、MOD-26 一行没改

### A1 以遭遇结果决定去向

- 一个 `P07EscapeOddsPractice` 走到底：趁乱经 `Mod26ChaosHost.preview / submit / settle` 取本遭遇唯一结果（同号重发只回原判定）
- 轻装一格（伤药）有探头 1 点 = 85%：掷 84（种子 20261391）离开，判负拒 `no_fight`、没有求饶账、不记战斗；掷 85（种子 20261283）开战，记一场
- 判负只走原服务 `lose`，从当时余量与钱包建一次账（遭遇 1 → 求饶 1、余次 2、钱 30）；再判负拒 `mod44:booked`；胜利后、未选完时都拒 `no_fight`；换敌后交上一遭遇的凭据拒 `mod26:stale`，新遭遇不能判负
- 关趁乱：试不了（`mod26:off`），失手被迫开战与败后求饶照原
- 试算、提交、重发、结清都不动偷取余量（逐步账余次一直是偷后的 2）；结清一次，第二次 `mod26:settled`

### A2 只成交一次

- 同一遭遇接 `Mod37Tray.look / deal`；本层戳 = 有效键 @ 遭遇 @ 求饶号 @ 托盘实例 @ 讨价开否 @ 持牌 @ 账版本。报价后加放乙（新价更低）仍拒 `mod44:stale` 附新价；报价后关谈判拒；同一件放两次 `dup`；拒时钱、物、次都不动
- 八组合实走（钱包 30、余次 2、持两牌、只交 A、开讨价）：双开付 0 扣 1；仅谈判（关讨价）付 40 > 30 拒；仅讨价（关谈判）付 20 扣 1；双关付 60 拒。关趁乱的那四组由失手开战（失手本身用掉一次，余次 1）
- 构造对照（原价 100、钱包 40、余次 1、只交 A）：双开 0、仅谈判 40、仅讨价 20、双关拒 `short`；零次、钱包 0、交 A + 乙 按原价抵物成交，不扣次
- 成交前后各两次存读：账、钱、余次、战斗数、求饶账、成交号一致；读回后重发只回原结果；换敌后拿旧报价拒 `mod44:stale`（不回放旧成交号）
- 逐件保留 / 交出与守恒见证据第二、三节

### 阻断调用点

- 原演练 `deal` 按持牌递 cards、没有报价戳：求饶页统一走 `Mod44Flow.deal`（`Mod44Flow.BLOCKED`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_44`（本支 `a217d4e6a`） | 通过 10 项（MOD-26 不在：只拒不写） | 0 |
| 同上（配套副本：本支 + #1858 `2286f891e` 的 mod_26） | 通过 42 项 | 0 |
| 同上 `-- test_mod_26`（配套副本） | 通过 63 项 | 0 |
| 同上 `-- test_mod_37` | 通过 38 项 | 0 |
| 同上 `-- test_p07_escape_odds` | 通过 1331 项、3 个套件 | 0 |
| 同上 `-- test_p07_trial_ransom` | 通过 320 项、2 个套件 | 0 |
| 同上 `-- test_layering`（本支与配套副本） | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_44_escape_ransom.gd`（配套副本） | 84/85 + 21 步逐步账 + 八组合 + 构造对照 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`a217d4e6a` 独立工作树） | 通过 62337 项断言、448 个套件；退出码 1 只来自基线（3 条 `bake.gd` 整除警告 + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面文字；战斗本身用演练的判负 / 胜利替身（实战结算由宿主给）；MOD-26 合流后本支单跑的 10 项自动变成 42 项

### 想请 Codex 定的四点

1. 求饶账按遭遇号只建一次；同一遭遇再判负一律拒 —— 照这样？
2. 换敌后旧成交号不回放（拒 stale），同一遭遇里才按首次回执重放 —— 照这样？
3. 关趁乱时开战走失手被迫，失手本身照原规则用掉一次偷取机会 —— 八组合按这条路线列，可以？
4. 本层戳把托盘实例与讨价开关也算进去，换过托盘的旧价哪怕更低也拒 —— 照这样？
