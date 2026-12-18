# MOD-65 · 先手准备与识破的自动结算 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-65](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m65) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · b04ea8c2 |
| 认领时间 | 2026-12-17 23:34 UTC |
| 基线 | `fe399ddbf7b1ecd351fd00ffefca93ffbdb4f827`（#1754，T23） |
| 分支 | `collab/mod-65-headstart-view-r1` → `collab/p07-t23-headstart-trial-r1` |

## 写入范围

本记录与同级 `MOD-65-evidence/`；新增 `core/run/mod_65/`、`tests/**/test_mod_65_*`、`tools/mod_65_*` 及对应 UID。T23 样例、原闪避服务、战斗编译、存档、注册表、界面与双语总表只读；公共入口与正式接线交一线。

## 下一交件点

A1：在背包冻结 01P1 资格与既有识破份数，分开查询 `combat.head_start` 与 `combat.see_through`；用 P07TrialHeadstart 的事件与原闪避服务自动结算。核洞察 1 / 2、直伤 8、掷 99：抵扣 6 / 8，实掉 2 / 0，仅后者两次自主命中 +3、+6；关先手仍可全挡，关识破保留首次加伤；一项关闭不清另一项、洞察或持牌。补自损、反击、落空、多段、重复事件、中途读回；逐次记抵扣、实损与来源；坏值、缺件、交叉关闭、同号重放与两轮存读。

## 交件（2026-12-17）

- 可测提交：`e0ab34d4d`（基线 T23 `fe399ddbf`；之后只加本记录与证据）
- 新增：`core/run/mod_65/` —— `Mod65Keys`（`combat.head_start` = 01P1 先手准备；`combat.see_through` = 识破，沿用 MOD-62 键名、不依赖其代码；未设置 = 原版开）、`Mod65Config`（非布尔只停本项 invalid、原服务不在 = 两项 absent、未知键留不启用）、`Mod65Fight`（开战冻结持牌 / 识破份数 / 洞察，分开查询 `head_of` / `see_of`；按 T23 `P07TrialHeadstart.events` 的序列把事件依次送进原 `P07AndreusCombosDodge.mine` / `foe` / `other_loss`；关着只把递进 `fresh` 的 head 换成 false 或 see 换成 0；`open` / `next` / `finish` 分步，`fight` 一次打完；开战号锁定）、`Mod65Run`（存读含未打完的一场 + `HOST_POINTS`）；测试 `tests/run/test_mod_65_headstart.gd`（58 项）；工具 `tools/mod_65_headstart.gd`；证据 [MOD-65-evidence/table.md](MOD-65-evidence/table.md)
- 原闪避服务、T23 样例与原测试一行没改；演练的猜题、选样本、提示不进入结算（q 里出现也忽略，回执无此字段）

### A1 先手准备与识破分开开关（亲测，洞察 1 / 2、直伤 8、掷 99）

| 开关 | 洞察 1：抵扣 / 实掉 / 两击加成 | 洞察 2：抵扣 / 实掉 / 两击加成 |
|---|---|---|
| 全开（= T23 原回执） | 6 / 2 / +3、+0 | 8 / 0 / **+3、+6** |
| 关先手 | 6 / 2 / +0、+0 | 8 / 0 / +0、+0（仍全挡） |
| 关识破 | 0 / 8 / +3、+0 | 0 / 8 / +3、+0（保留首次加伤） |
| 全关 | 0 / 8 / +0、+0 | 0 / 8 / +0、+0 |

- 每种开关下回执里的冻结事实都是「持 01P1、识破 1 份、洞察不变」：关一项不清另一项、洞察或持牌
- 坏值只停本项（识破写 "x"：先手照开，+3、+0）；原服务不在：两项 absent

### A2 边界

- 中途自损 1：两击 +3 / +0；开局先损：都不加；原防御全挡（来袭 0）：识破没用上，+3 / +6（关识破也一样）
- 反击、自主落空不计次，之后的自主命中 +6；三段命中只记一次；追加来袭 1：识破已用尽，不再抵，实掉 1
- 重复事件（m1、f1 ×2、m2 再送）：只回原结果，合计不变
- 不持 01P1：先手不生效（not_held），识破照抵；没有识破：先手首次 +3；两份识破（洞察 1）抵满 8
- 冻结事实坏值（持牌非布尔、份数或洞察非整数或为负）与未知场景：拒绝，不开战
- 逐次账：每个事件列来袭、掷、识破抵扣、实损、先手加成（第几次）、来源（see / head / 闪避判定）、是否重发

### 锁定、中途读回、旧回调

- 打完后改开关：同号只回原回执
- 同号未打完再开：拒绝 open，不另开一场；拿旧副本再走一步：拒绝 stale；打完后旧回调：done
- 每一步后存读两轮（存档时开关已改为全关）：开战快照不变，逐步抵扣 / 实损 / 加成与一次打完一致（见 table.md 最后一节）；开关（含坏值）与回执两轮读回一致；旧档无 `mod65` = 全开

### 阻断调用点

- 原 `fresh` 只认持有的先手 / 识破；最小接口：战斗宿主在键关着时递 `head = false` / `see = 0`（`Mod65Fight.head_of` / `see_of`），冻结事实照留（`Mod65Fight.BLOCKED`、`Mod65Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_65`（`e0ab34d4d`） | 通过 58 项断言 | 0 |
| `godot --headless --path . --script res://tools/mod_65_headstart.gd` | 八个场景 × 洞察 1 / 2 × 四种开关 + 主线逐次账 + 重发 + 中途存读对照 | 0 |
| `WARN_PORT=6031 bash tools/warnings.sh` | 只有基线 3 条 `tools/field_kit/bake.gd` INTEGER_DIVISION，本卡 0 | 3 |
| 字集核对（新 .gd 对 assets/fonts/charset.txt） | 无缺字 | — |
| `SKIP_WARNINGS=1 bash tools/test.sh`（快速层，`e0ab34d4d` 工作树） | 通过 62444 项断言，453 个套件，SCRIPT ERROR 0；非预期 ERROR 5（子窗口 exclusive）全是基线 | 1（只因基线） |

### 未覆盖 / 待验

- 正式实局、真人、实机、界面、双语；真实战斗结算接线与 MOD-62 的升级接入不归本卡

### 想请 Codex 定的四点

1. 冻结事实缺项时用样例（持 01P1、识破 1、洞察 1），坏值拒绝开战 —— 照这样？还是缺项也应拒绝？
2. 关识破时回执的「识破份数」列有效 0、冻结事实仍记持有 1 —— 照这样？
3. 开战号锁定且分步：同号未完不另开、旧副本 stale、打完 done —— 照这样？
4. 开关不在战中改：存档时换了开关，读回后未完的一场仍按开战快照打完 —— 照这样？

### 余量

本卡交出后，已发布、可按序接续的是 MOD-66 → 67 → 68，待接 **3**。下一张 MOD-66。
