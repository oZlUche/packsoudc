# P07-L1-03 r1 · 第三段：手选主标、跨局发现与偏好、不抬数值的生效路线（claude-1 简报）

- 卡：[P07-L1-03](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-03.md)「自测与交接」1～3，按 [hunt-combat 裁决](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#hunt-combat) 与 [sun-live](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#sun-live) 的「回 #1531 补手选主标、收藏和普通数值路线」。
- 分支 `collab/p07-l1-03-hunt-run-r1`，原认领 `0b0fd6b57`，PR [#1531](https://github.com/oZlUche/packsoudc/pull/1531)，候选，勿合并。前两段简报：[2026-12-16-claude-1-P07-L1-03-hunt-run.md](2026-12-16-claude-1-P07-L1-03-hunt-run.md)。
- 代码 `c4c228ab0`（手选主标 + 账号发现与偏好）、`d9c6f6824`（路线测试与找路线工具）。**可测 SHA = `d9c6f6824`**。
- 修复线 PR（#1536 空甲措辞、#1544 文案、#1547 待打键归一）未合进本分支，按修复线自己的交付为准。

## 1. 手选主目标

- `P07HuntRun.plan(foe, second, stage1, stage2, main)` 多返回 `mains`：对手此刻实有的本领（护甲 / 恢复 / 攻击节奏，原推荐排第一；暴露只是兜底，不能选）。`main` 给了且是实有的就用它，否则回原推荐。副目标按主目标刷新。
- 战前面板 `P07HuntRunPick`：对手有两样以上本领时多一行「主目标 / Main mark」，一枚一键，默认原推荐亮着。改主目标：副目标回默认；已定的分标立即作废（发 `cancelled`，战前屏照取消处理，不消耗）。只有一种本领：没有主目标键、没有确认，照原拆解专拆。
- 确认 `submit(run, second, main)` / `GameFlow.hunt_run_submit(second, main)`：改过的主目标和副目标一起绑这一场，开战锁定，编译时 `P07HuntRunSplit.mark` 就是它（原 `HuntDismantle.mark`「填了就用填的」）。对手没有的主目标拒绝（`stale_window`），不悄悄换回推荐。未确认、取消、关开关：原拆解。
- 新文案只有「主目标 / Main mark」一枚键行标题（请定稿）。

## 2. 跨局发现与偏好（同 1F 的存读）

- `MetaState.hunt_share` `{discovered, prefer}`：旧档没有、坏值 = 未发现。存读同 `earth_share`。
- 结算（`GameFlow` 结算那一处，和 absorb 同一次落盘，战败也留）：本局确实「改落副目标且真的拆掉了东西」才记（`P07HuntRun.commit`），重复结算不重记；只见过第一档线索不算。默认不推荐。
- 偏好：`P07HuntRun.set_prefer`；`GameFlow.hunt_memory_open()`（候选开关开着、账号已发现）/ `hunt_memory_prefer(value)`（写不成退回原值）给 L1-06 的万神院入口用。本卡不加万神院行（狩猎正式入口归 L1-06，见 #1551 简报末节）。
- 开局 `P07HuntRun.start(run, meta)` 拍下偏好；在途改偏好不追改这一趟。开了偏好的一趟，奉狩猎的普通选牌不用再见线索就附一块，标题「选用【分标】」、键「选用」；仍要玩家接受、战前确认，跳过照常。读档保留开局拍下的偏好。
- 与大地、日神的记录各自一份，互不相干；改信离开狩猎照原停用。

## 3. 不抬数值的生效路线（受控身份，标清控制条件）

- 控制条件：测试开局（`tests/run/test_god_cards_388.gd` 的 `_start`）直接奉狩猎（狩猎没有专属牌，正式入口未开）；背包换成**真实的中期装备**：`plate_cuirass`、`legion_tower_shield`、`bonesteel_greatsword`、`greatsword`、`longbow`。生命、伤害、对手、计点一律不改；接受试用直接写本局状态（选牌附属位另有界面路线）。
- 先试过起手两把长剑：种子 1～60 里带护甲、能分标的对手有 10 处（守卫、蛮兵、盾墙、狂战士、处刑者），全都在第一档前倒下；只会出手的对手只有攻击节奏一种，不能分标。换真实中期装备后 10 处里 9 处打到第二档改落攻击节奏 −9%（工具 `tools/p07/p07_hunt_run_route_seeds.gd`，`HUNT_KIT` / `HUNT_DEBUG` / `HUNT_PLAN_ONLY`）。
- 定下的路线：**种子 5、点 32、普通战斗、蛮兵（护甲 + 武器）**。
  - 默认主目标护甲（原推荐）、副目标攻击节奏：真实 `fight_content` 打一场，16 秒获胜；第二档改落攻击节奏第一档，实际 −9%（3 层 × 3%）；本局发现；结算记进账号、默认不推荐。
  - 改主目标攻击节奏、副目标护甲：主目标第一档 −9%；第二档改落护甲时护甲已空，实际 −0，不补主目标、不记发现（「主节奏、副空甲」对照）。
- 「主甲副恢复」对照沿用第二段 `run_split_battle`（构造对手护甲 100 + 每秒恢复 20：第二档改落恢复 −2）；本段 `run_main_battle` 补「主恢复副甲」：主恢复第一档 −2，第二档改落护甲，恢复轴只落 −2。

## 自测

- `tests/run/test_p07_hunt_run_main.gd` 50 项：主目标可选范围、副目标刷新、拒绝、主恢复副甲那一场、改过的主目标绑定 / 锁定 / 编译、账号发现与偏好、存读与坏值、路线。
- `tests/ui/test_p07_hunt_run_main_ui.gd` 14 项：面板三键、改主目标刷新副目标、已定作废、只有一种没有键；`hunt_memory_*` 写账号并落盘；「选用【分标】」。
- 狩猎全部套件 `-- /test_p07_hunt` 185 项通过。告警 `bash tools/warnings.sh` 共 3 条（bake.gd 基线），本段 0。
- 全量：`GODOT=/usr/local/bin/godot bash tools/test.sh --full`（独立工作树，`d9c6f6824`）：61408 项断言 / 451 个套件，SCRIPT ERROR 0，1215 s；4 项失败全是 168 字体覆盖：路线扫描工具注释用了字集外的「逗」，已在 `21bd6686b` 改掉，`test_fonts_168` 重跑 42 项全过。其余 EXIT=1 只来自基线：5 条独占窗口 ERROR（#1395）与 3 条 bake.gd 告警。

## 缺口

- 副目标**中途失效**（开战时在、第二档前没了）只在二线 L2-01 判定测试里有；实战对手的本领开战后不会消失，暂无真实路线。
- 不抬数值路线用的是受控身份与真实中期装备；正式入口出征归 L1-06。
- 截图：本段只加一行主目标键，未单独出图（第二段面板截图照旧）。
