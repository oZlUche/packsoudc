# P07-1D r1 · 在一次真实战斗里看清防护给了谁（claude-1 简报）

- 卡：[P07-1D](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-1D.md)，会话 `98fac93e`
- 分支：`collab/p07-1d-earth-events-r1`（基线 `fed319a98` = P07-0），PR [#1476](https://github.com/oZlUche/packsoudc/pull/1476) → `collab/p07-0-earth`，候选，勿合并
- 认领 `d62d43b58`；代码 `3a1aebd2e`（记账、反馈、测试）+ `9fd9331b8`（折行、样例与截图工具、证据）
- 不依赖 P05、P06、二线模块；1A、1B 只作对照，未引入
- 变更记录：v11.92

## 做了什么

### 1. 取数：编译实际采用的那一份

- `BattleCompiler.compile` 在「奉大地才加大地守护」那一步，把 `BuildLayers.earth_guard_grants` 的结果原样留在 `CombatantSpec.earth_grants`（`[{from, to, amount, role}]`），再照旧加格挡。数值、顺序、随机数都没动；结算内核不读这个字段。
- `NodeEvents._fight` 的 `last_battle` 多带一项 `rng_seed`（这一场的战斗种子）。

### 2. 确认：真实战斗结果交到 GameFlow 时（`core/run/p07/earth_events.gd`，`P07EarthEvents`）

- `GameFlow` 收 `battle_finished` 的那一处，**大地试用开关（`settings.earth_trial`，默认关）开着**才调 `P07EarthEvents.receive`。
- 取这一场 `last_battle.player`（开战那一刻编译的快照）的 `earth_grants`：有效信仰必须是大地；只挑「来源 ≠ 目标」的那几对（支柱盾分给了邻盾）。只给自己（大地位自得 2、没有邻盾的支柱自得 1）、穹顶（没有贡献）都不算传递。
- 事件键 `earth|档|远征|节点:战斗种子:第几场|来源>目标`。档 = `settings.save_slot`；第几场 = 这次远征已打场数（`tally` 胜 + 负，结果交来前已记上）。战斗种子按节点定，同一点退回再打种子相同，靠场次分开；同一结果再收一遍场次不变，键不变。
- 一条事件：`{key, slot, run_id, battle, node, from, to, from_def, to_def, from_cell, to_cell, from_gain, to_gain, role, faith, won}`。记进 `RunState.earth_events`（只随局内档，没有不写键，读档逐条核对字段、整数还原）。
- 不记的：预览 / 试摆 / 演示编译（没有战斗结果）、秒杀（`smite`）、没有战斗种子的、不奉大地的、开关关着的。

### 3. 反馈：战后关键反馈里多一行

- `PostBattleFacts` 新类型 `earth`，跟在原有两条之后，不占它们的名额。文字：「【大地守护】甲自得【格挡】+1，分给乙【格挡】+1」/ “[Earth's Guard] A kept +1 Block and gave B +1 Block”。两面同名时各带格子坐标（从 0 起，左上角，和试摆窗口一致）。
- 这一行是字，不是键（没有战记证据可跳）。左半边放不下就折行，不钻到「继续」底下。
- 回放簿不显示这一行（回放簿只读战斗记录）。

## 证据

- 给 1B 的可重放事件样例：`tools/p07/earth_events_sample.gd` → [earth_events_sample.json](../../reports/testing/evidence/2026-12-15-p07-1d-earth-events/earth_events_sample.json)。1A 四种摆法各打一场真实战斗：`pillar_pair` 1 条事件，`moved_apart` / `ground` / `dome` 0 条；每种都附编译贡献和「同一结果再收一遍」的返回与账上条数。
- 截图：`tools/p07/earth_events_shot.gd`，中英 × small / medium / large 战斗结束画面 6 张，[evidence/2026-12-15-p07-1d-earth-events/](../../reports/testing/evidence/2026-12-15-p07-1d-earth-events/)。

## 验证

| 项 | 命令 | 结果 |
|---|---|---|
| 专属 | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_earth_events` | 2 套 95 项通过，退出 0 |
| 相邻 | 同上 `-- /test_p04 /test_p07 /test_god_earth /test_battle` 等 | 21 套 2603 项通过；`/test_p04_facts /test_battle` 9 套 509 项通过 |
| 完整 | `bash tools/test.sh --full`（`545b5f944`） | 60151 项 / 441 套全过，SCRIPT ERROR 0；静态警告只剩旧的 3 条 `tools/field_kit/bake.gd`（#1364）；另有 5 行非预期 ERROR「child window exclusive」，来自基线 P07-0 的 `tests/ui/test_p07_earth_trial_ui.gd` frame_trial_fit（单跑该套件同样 5 行，相关文件本分支未改），已转修复线。退出 1 只因这两项 |

专属覆盖：

- `tests/run/test_p07_earth_events.gd`（奉大地的真实一局 + 7×7 草稿，地图上第一处普通战斗真打）：
  - 1A 四种摆法，预期照卡手抄：甲 (1,1) 乙 (3,1) → 一条，甲自得 1、乙得 1，两面都是钢圆盾、位置 (1,1)/(3,1)，事件键逐字核对；乙 (4,1) → 编译只有甲自得 1、不记；甲 (0,1) → 编译只有甲自得 2、不记；甲 (2,2) → 编译没有贡献、不记。
  - 同一结果再收：原样返回，账上不加；同一点再打一场：另一条；存读往返逐字相同；读不懂的条目丢掉；没有记录不写键。
  - 预览编译看得到贡献但不记；秒杀、没有战斗种子不记；奉太阳不记。
  - 同种子两局，一局记账、一局不记：战果、战斗种子、之后的随机数流、下一次抽牌都一样。
- `tests/ui/test_p07_earth_events_ui.gd`（正式开局、出发页选大地、普通搜索翻出钢圆盾、入包挂上大地守护）：甲挪进 7×7 草稿支柱位、乙同名贴着放 → 打一场 → 战斗屏看完，中英各一行原文（英文期望手写）、记一条、来源 / 目标 / 各 +1；开关关着同一条路：不记、不说、战果与随机数一样。

## 缺口与待统一验证

- **正式背包摆不出 2×2 支柱**：正式开局的背包是 7×6，2×2 的盾放进去要么贴边（大地）要么碰到最深一圈（穹顶）。真实流程测试里盾是真实搜到、真实挂上的，但摆放用了 1A 的 7×7 草稿换掉这一局的棋盘。正式背包里能不能出现这种传递，取决于以后背包变大或盾的形状，请 Codex 看是否要另开一条。
- 打的是地图上第一处有敌人的普通战斗（`fight_content`，和搜索遭遇、猎手同一条真实战斗路），没有走「移动到点 → 战前准备 → 开战」，因为种子 38 出生点旁没有普通战斗点。
- 测试卫生：战前 / 战斗铜面板记着「见过的最大尺寸」（`GameScreen._duel_min`，静态）。7×7 草稿比正式背包高，界面测试收游戏时清掉，否则后面 157 套件的面板高度会超（第一次全量就是这样失败了 3 项，已改）。
- 真机：手柄 / 触屏下这一行的可读性；英文 large 档这块会略压到时间轴上沿（框按左半边竖着居中）。

## 请 Codex 定

1. **措辞**：「【大地守护】甲自得【格挡】+1，分给乙【格挡】+1」，坐标写法「钢圆盾（1,1）」。
2. **战斗键**：卡上写「按档、远征、战斗」；战斗种子按节点固定，所以我加了「第几场」区分同一点再打。是否认可。
3. **正式背包摆不出 2×2 支柱**（见上）。
