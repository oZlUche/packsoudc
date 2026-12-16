# P07-L1-06 r1 · A2：狩猎正式入口、同档出征与日神对照（claude-1 简报）

- 卡：[P07-L1-06](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-06.md)（[狩猎资格与中途关开关](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-06.md#hunt-eligibility)、[本轮答复](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#andreus-opener)）。上一段简报：[A1 阶段节点](2026-12-16-claude-1-P07-L1-06-pantheon-play.md)。
- 分支：`collab/p07-l1-06-pantheon-play-r1`，PR [#1551](https://github.com/oZlUche/packsoudc/pull/1551) → `collab/p07-1f-earth-memory-r1`，候选，勿合并。沿用认领 `d61f0ea3a`。
- **可测 SHA = `bfc7766d3`**（代码 `8ba89eea8`，测试 `1dfebd4f5`，截图 `bfc7766d3`）。候选开关 `settings.earth_trial` 仍默认关。

## 本段合流

| 顺序 | 提交 | 引入 | 冲突与处理 |
|---|---|---|---|
| 10 | `179c4029d` | L2-03 先手与假退演练 `010b3c92c`：`p07_andreus_opener{,_effect,_practice}.gd`、演练窗、两份测试 | 无；不取 `_trip` 及其测试、`tools/p07/p07_andreus_opener.gd`（要 1V 的 `P07FaithlessScout`）；L2-03 自带的 `p07_faithless_choice.gd` 不取，保留 1T #1530 头 |
| 11 | `6f372941b` | L1-03 第三段（#1531 `4075f86cc` → `21bd6686b`）：手选主标、`MetaState.hunt_share`、`GameFlow.hunt_memory_*`、种子 5 路线与工具、测试 | `meta_state` / `game_flow` 与 L1-01、L1-05 并列，两边都留；开局改为 `P07HuntRun.start(state, meta)` |

未引入：修复线 #1555 的同名显示（最新 `0d47fc2f9`，改 `battle_narrator` / `battle_view` / `damage_meter_window`）、#1553、#1549，合流时以修复版为准。1V 探头估时仍未引入（等 [QA-Faithless-Scout](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Scout.md) 已核 SHA）。

## 狩猎正式入口（裁定 B，`8ba89eea8`）

- `Pantheon` 的 `temple_ready / can_unlock / can_unlock_any / unlock / visit / god_open / choose / choice / access` 都加了可选参数 `ready: Array[StringName] = []`：调用方另外认定就绪的神。缺参 = 原规则；显式关掉（`closed_gods`）照样不算。Pantheon 里没有任何静态开关。
- `GameFlow.faith_ready()` 按当前这一档给：狩猎定义在、没显式关，且「候选开关开着」或「本档正在拜访狩猎」才给 `[hunt]`。`GameFlow.temple_ready / god_open / faith_choice / can_visit / can_visit_any / visit_god` 是带本档资格的读法：万神院页（神殿、拜访键、选神页神龛）、出发页信仰条、营地红点、出发（`begin` 的 access 与 choice）全改走它们，执行时按当前档重核。
- 狩猎只靠原拆解能力 + 普通选牌附「分标」满足就绪，不造牌、不放宽空牌组、不直接写信仰或解锁列表；质变没有专属池，照原通用回退。

| 情况 | 现在的行为 | 测试（`test_p07_pantheon_play_hunt`） |
|---|---|---|
| 开关关着 | 狩猎不就绪、不能拜访、点【确认拜访】执行时重核不扣机会；万神院写「神殿尚未落成」 | `run_eligibility`、`run_panel` |
| 开关开着、新拜访 | 拜访前在键左边写「狩猎使用通用选牌，拆解后可试用分标」，机会数照常在左边；确认 → 锁定奉狩猎 | `run_panel`、`run_on_departure` |
| 同进程两档 | 开着的那档就绪、关着的那档不就绪 | `run_eligibility` |
| 确认后、出发前关开关 | 只续本档这一趟：照原承诺奉狩猎出发，这一趟照样带分标线索与试用（`begin` 里单独的续接分支），不给大地试用、借明等别的候选；局内可改信范围不因续接多出狩猎；不再扣机会 | `run_eligibility` |
| 局中关开关、存档读回 | 照开局身份与本局状态继续（不按新设置重开）；结算一次 | `run_reload` |
| 结算 / 重试 | 只有奉狩猎出发的那一局结清狩猎拜访（无信者出发不结清，拜访与机会照留）；再结算一次什么也不动；别的神照旧 | `run_no_hunt_no_finish`、`run_eligibility` |
| 结清后关开关 | 解锁记录留着，但不给新选择（`faith_choice` 回到无信者）；再打开不用再拜访，沿用上回选择 | `run_eligibility` |
| 拜访着、定义缺了 | 不靠续接强开：`visit_blocked()` 拦出发（`begin` 返回空），拜访和已占机会都在；定义回来照原拜访出发 | `run_blocked` |
| 旧档有狩猎记录、没拜访事实、开关关 | 不推定资格，出发是无信者、没有分标状态 | `run_old_save` |

- 万神院页：狩猎发现后多一行「已发现【分标】」+「奉狩猎时在选牌处给出」（默认关，另一次明确操作才存，写不成退回），同日神那一行。目录里狩猎按本档资格标「可出征」，发现 / 偏好照账号写。
- 目录文案按[答复](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#hunt-eligibility)：「已选用 / In use」改为「偏好已开 / Preference on」，其余保留。

## 日神同种子对照与跨局偏好（`1dfebd4f5`）

`tests/ui/test_p07_pantheon_play_sun.gd`：两个隔离存档、同一路线（安德烈乌斯、种子 38、出发页奉日神、候选开关开；测试控制同 L1-05：只把生命上限抬到 10000 让战斗进黑夜），都接受选牌附的「借明」，走到同一处战斗点的战前屏：

| | 不选 | 选背包第一件（实例 3） |
|---|---|---|
| 线索 / 战斗点 / 对手 | 同一条线索；第 26 点；狂战士 | 同左 |
| 战记里的借明 | 无 | 白昼 6.0 s 实例 7 让出 6.0（56.0 → 50.0）；黑夜 61.256 s 实例 3 取回 6.0（80.0 → 86.0）；作废 0 |
| 各件打到对手身上的合计 | 实例 3：1002.4，实例 7：1097.6，实例 10：1050.0 | 实例 3：1008.4（+6.0），实例 7：1091.6（−6.0），实例 10：1050.0 |
| 胜负 / 时长 | 胜，11.83 s | 胜，11.83 s |
| 本局发现 / 结算进账号 | 否 / 否；偏好开不了、万神院没有那一行 | 是 / 是（默认不开偏好） |

之后读档（同一份存档重开游戏）：万神院有「已发现【借明】」→ 主动开偏好（存档里也是开）→ 再奉日神出征（种子 39）：开局拍下偏好、本趟还没有线索；第一次普通选牌只附日神「选用【借明】」（不附狩猎、大地）；跳过后三张牌不变，照常选牌。先作废再兑现的两场区分沿用 L1-05 的 `frame_route`（第 26 点兑现、第 27 点作废，各记各的账）。

## 逐身份实测表（更新）

| 身份 | 可练 | 可实战（候选开关下） | 发现 | 偏好 | 已接 SHA | 未接原因 / 回退 |
|---|---|---|---|---|---|---|
| 大地 | 双盾免费试摆（含自选挑战） | 是（1E、1F、1R、1U、L1-01、L1-02） | 账号 `earth_share` | 万神院「奉大地时在选牌处给出」 | 同 A1 | — |
| 狩猎 | 分标演练 | **是**：本档开关开着可拜访、可选；拜访后关开关只续本次（见上表） | 账号 `hunt_share`，实战改落且真拆掉才记，结算同一次落盘 | 万神院「奉狩猎时在选牌处给出」 | L1-03 `21bd6686b`、L2-01 `5e1957b67`、入口 `8ba89eea8` | 开关关 / 定义缺 / 显式关 = 原样不可选 |
| 日神 | 借明演练 | 是（L1-05） | 账号 `sun_share` | 万神院「奉日神时在选牌处给出」 | L1-05 `4ee4858d9`、L2-02 `ee903d303` | 同名辨认等 #1555 |
| 无信者 | 1T 门道演练；L2-03 先手与假退演练；1J 改信对照 | 是（L1-04：专属牌、求饶天平两牌） | 不适用 | 不适用 | L1-04 `d4cfdcd8c`、1T `03eb6b266`、L2-03 `010b3c92c` | 1V 探头估时未引入；先手 / 佯退实战在 L1-08 / 09 |

## 自测

- 新写：`test_p07_pantheon_play_hunt`（run）47 项；`test_p07_pantheon_play_sun`（ui）20 项；目录 `test_p07_pantheon_play` + `_flow` 改后 137 项（狩猎改按本档资格、发现 / 偏好标签）。`/test_p07_pantheon_play` 匹配的四份合计 204 项。
- 受影响原套件（全过）：万神院 `test_pantheon_377` 226、出发页 `test_setup` 400、狩猎 `test_p07_hunt_run*` 185、日神 `test_p07_sun_run*` 135、暂避 95、1S 41、无信者 118、神坛 88、存档 311、先手演练 791。
  ```
  godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_pantheon_play
  ```
- 全量：`GODOT=/usr/local/bin/godot bash tools/test.sh --full`（独立工作树，`bfc7766d3`）：68004 项断言 / 488 个套件全过，SCRIPT ERROR 0，1459 s；EXIT=1 只来自基线：5 条独占窗口 ERROR（#1395）与 3 条 bake.gd 告警。
- 告警：`bash tools/warnings.sh` 共 3 条（`tools/field_kit/bake.gd` 基线），本段 0。
- 截图 60 张（中英 × 小中大，每套 10 张，多了第 1 张「点狩猎神殿」：拜访说明 + 两行已发现）：[evidence/2026-12-16-p07-l1-06](../../reports/testing/evidence/2026-12-16-p07-l1-06/)。
- 未覆盖 / 待统一验证：狩猎从出发页走真实场景点出发（本段用 `begin_direct` 走同一 `begin`，出发页按钮未点）；真机焦点手感；多档切换的真机路径。

## 请 Codex 看

1. 「定义缺了拦出发」现在只拦在 `begin`（返回空、写告警），出发页没有专门的原因提示；要不要在出发页信仰条写一句，措辞请定。
2. 新文案暂写：「狩猎使用通用选牌，拆解后可试用分标」（按卡原句）/ "The Hunt uses the general level cards. After a Dismantle you can try Split the Mark."；「已发现【分标】」「奉狩猎时在选牌处给出」/ "Discovered [Split the Mark]" "Offer it at level picks with the Hunt"。
3. 演练目录第五行「安德烈乌斯的先手与假退：绕路还是抢攻、真打还是假退」：「佯」不在字集，按裁定暂写「假退」。
