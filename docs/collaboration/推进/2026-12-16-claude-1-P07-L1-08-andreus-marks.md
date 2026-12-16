# P07-L1-08 r1 · A1：安德烈乌斯【暗记】直走还是绕路（claude-1 简报）

- 卡：[P07-L1-08](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-08.md)；规则按[开场裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#opener-rules)第 1、2 条。
- 分支：`collab/p07-l1-08-andreus-rush-run-r1`（基线 L1-06 固定代码 `3c2bc9731`），认领 `56d18d6a2`，PR [#1573](https://github.com/oZlUche/packsoudc/pull/1573) → `collab/p07-l1-06-pantheon-play-r1`，候选，勿合并。
- 引入：`b9e149256` 按代码 SHA 取 #1548 `010b3c92c` 的 `core/run/faith/p07_andreus_opener{,_effect,_practice}.gd` 与 `tests/run/test_p07_andreus_opener.gd`（188 条照过）；不取同趟工具、演练窗。与 #1551 `179c4029d` 引入的是同一份文件。
- **A1 可测 SHA = `794735c89`**。

## 入口

出发页点「无信者」→ 安德烈乌斯出征 → 6 / 12 / 18 / 24 / 30 级正常质变位：原通用回退 + 谈判、**暗记**、讨个价（一位一张）→ 拿暗记之后，每次步行到达普通点，相邻的普通战斗点从这个方向记一笔 → 地图上箭头指向战斗点，纸签写「+记多削 · 共削」→ 走进那一点的战前屏，偷袭键旁写这一场会削多少 → 偷袭。

## 接到真实行军的地方

| 项 | 落点 |
|---|---|
| 规则 | 全用 L2-03 的 `P07AndreusOpener`（`on_arrive / refresh / on_enter / view / pct_of / cut`），不另写一份判定 |
| 到达 | `RunState.stepped`（走完一步、这一步的事都发生完之后；`reason = &"step"` 才算步行，事件挪走、原地耗时不算），`P07AndreusRushRun.on_stepped` |
| 已知 | 地图上看得见那一点的敌人（`NodeTooltip.hides_enemy` 的反面） |
| 开战 | `NodeEvents._fight` 在调开战钩子那一刻记下 `fight_node`；`RunState` 的 before_battle 钩子先调 `P07AndreusRushRun.before_battle`，再让立了旗的技能改对手：点自己的普通战斗（`type = battle` 且点的实际类型是 battle）算进场，清掉这一点的记；立了偷袭旗又有记 → 撤掉偷袭旗、按「基础 30% + 每记 5%」合计后用偷袭原本的取整只算一次。次数在立旗时已扣，只扣一次 |
| 不吃也不清 | 搜索遭遇、猎手、精英、核心、事件里别的打法 |
| 存读 | `RunState.andreus_rush`（{v, chapter, seen, marks, log, last}）；没拿过不写键，旧档逐字节不变。账上的章不是这一章就当新账 |
| 改信 | `P07FaithlessRun.holds` 为假时不加新记、不画、不用 |
| 选牌 | `P07FaithlessRun.WIRED` 加 `01P4`；牌名「暗记 / Marks」，说明照裁定第 8 条短句 |
| 地图 | `ui/game/p07_andreus_rush_run_layer.gd`：盖在路网上、读数层下，不接鼠标；每一记从来向那一点朝战斗点画一支短箭头，战斗点上方一张纸签「+10% · 共 40%」 |
| 战前屏 | 偷袭键旁一行「【暗记】×2：偷袭多削 10%，共削 40%」（有记的普通战斗点才有） |

## 正式路线（`tests/ui/test_p07_andreus_rush_run_flow.gd`，61 条）

种子 38、出生点 7、出发页点「无信者」。图：26 狂战士（邻 15 搜索、16 搜索、34 撤离）；27 学徒法师（邻 17 事件、35 商店）。测试控制：生命上限抬到 10000，路上的仗打得过；削减、偷袭不碰。

| 步 | 结果 |
|---|---|
| 拿牌前走到 17 | 没有暗记账 |
| 站在 17 上拿暗记 | 不追认 |
| 走到 16 | 26 记一笔（来自 16）；34 撤离、7 出生不是战斗点 |
| 回到 17 | 拿牌后头一回步行到达：27 记一笔（来自 17） |
| 再到 16 | 到过，不刷新 |
| 走到 15 | 26 第二笔（来自 15）；26 +10% 共 40%，27 +5% 共 35% |
| 存档、读回（同一局） | 到过的点和记一样；读回后再到 16 不刷新（读回的局照样接步行） |
| 地图层 | 两张纸签「+10% · 共 40%」「+5% · 共 35%」 |
| 26 战前屏 → 偷袭 | 键旁「×2 多削 10% 共 40%」；狂战士生命上限 315 → 189（手算 315 × 0.6 一次取整；真打的那一场对手就是这个上限）；偷袭只扣一次；26 的记清掉，27 留着 |
| 27 战前屏 → 直接开战 | 键旁「×1 多削 5% 共 35%」；进场没偷袭：记清掉、不用、不扣次 |

另两场：

- `frame_cases`：出生点上拿暗记 → 8 搜索、9 事件：邻点 10 是精英，不记 → 19 随机点踩上揭晓，按揭晓后的类型算（非战斗即给 20、29 各记一笔）→ 构造：把 29 的敌人换掉、把 20 的类型改成事件 → 两处都清掉，账里写「换敌 / 换型」→ 26 留两记后，用 26 的敌人构造一场搜索遭遇、一场猎手打法（都立了偷袭旗）→ 记不动、不用 → 构造换章：旧记与到过的点都不带。
- `frame_without`：无信出发但拿谈判，同样走 16、15：没有暗记账、地图层没有行、战前屏没有那一行；26 偷袭照 30%（315 → 221，手算对照）。

L1-04 选牌测试期望由两张专属牌改为三张（谈判、暗记、讨个价；30 级才拿完），四个 faithless 套件同跑通过。

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_andreus_rush_run_flow` | 61 通过，退出 0 |
| `/test_p07_faithless /test_p07_andreus_opener /test_fonts_168 /test_layering /test_save /test_map_screen /test_prebattle /test_mechanic_log /test_node_events` | 1684 / 14 套件通过，退出 0 |
| `tools/warnings.sh` | 共 3 条（`tools/field_kit/bake.gd` 旧的），本段 0 |
| `tools/test.sh --full`（`794735c89`，独立工作区） | 67312 条 / 484 套件通过，SCRIPT ERROR 0，1558 s；退出 1 只来自基线：5 条独占窗口 ERROR（#1395）+ 3 条 `bake.gd` 警告 |

截图（`tools/p07/p07_andreus_rush_run_shot.gd`，中英 × 小中大，960 宽）：[evidence/2026-12-16-p07-l1-08-marks](../../reports/testing/evidence/2026-12-16-p07-l1-08-marks/)，每组 4 张：1 六级位三张专属牌、2 地图上 26 两支箭头与纸签（截图时关了候选开关，免得大地试摆的提示框挡图；本基线上暗记不看这个开关）、3 26 战前屏偷袭键旁一行、4 偷袭后开场。

## 未覆盖 / 交检验线

- 「反复横跳、传送」：横跳靠「到过不刷新」覆盖；传送、强移走 `reason ≠ step`，规则层有，正式图上没找到能传送的样本，未实测。
- 两条以上不同来向的封顶（`M_FULL`）在正式图种子 38 上 26 只有两个普通邻点，没走到第三个方向；规则层由 L2-03 的 188 条覆盖。
- 暗记牌面图标空圆（同谈判、讨个价在本基线上）；纸签字号沿用地图签 12 号，要不要更醒目请 Codex 定。
- 真机：待统一验证。
- 合流：L1-06 在 A2 之后分批合流时取 `b9e149256`（与 `179c4029d` 同文件可跳过）、`794735c89`（`run_state.gd`、`node_events.gd`、`map_screen.gd`、`prebattle_screen.gd`、`p07_faithless_run.gd` 为小段增量；与 L1-07 都改 `WIRED`，合流时两张都留：`["01P2", "01P3", "01P4", "01S2"]`）。

## 下一步

A2 改选抢先（01S1）：合法偷袭确认前选定时武器，基础 20%、首动提前 1.5 秒。
