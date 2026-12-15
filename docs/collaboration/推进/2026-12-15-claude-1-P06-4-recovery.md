# P06-4 同章追索与再次撤离 · claude-1 简报

2026-12-15 · [P06 并行执行单](P06-parallel.md) · [P06 规则与 C1～C12](P06.md) · 认领记录 [工作中/claude-1/P06-4.md](工作中/claude-1/P06-4.md)

## 交接信息

| 项 | 内容 |
|---|---|
| 任务与轮次 | P06-4 r1，线程 `claude-1`，会话 `065aac58` |
| 分支与父版 | `collab/p06-4-recovery`，父版 `e123155b5`（P06-3 可玩代码） |
| 二线模块 | 4A 按代码 SHA `40f694e3a` 引入 `core/run/p06_recovery_location.gd`、测试与两个 UID，未改。4B（次数与到期）还没交出：`P06Recovery.advance` 先找 `res://core/run/p06_recovery_window.gd`，有就调它的 `advance(state, event)`，没有就用本地同表版本 `_fallback` |
| 代码 | `9d505ca00` |
| PR | [#1413](https://github.com/oZlUche/packsoudc/pull/1413) → `collab/p06-3-loss`，候选，勿合并 |
| 开关 | 设置 → 开发 →「P06 托付试验」（默认关）。关着时不放、不扣，记录原样 |
| 下一项 | P06-5 基础重建（真实交易需稳定的 P05 制造服务，按卡上条件） |

## 玩家能做什么

1. 第一趟战败留下一份遗失行囊（P06-3），3 次机会。
2. 同一章正式再出发：行囊放到图上一个点，扣 1 次，这一趟可取。
3. 走到那个点，原件落到这个点的地上，弹窗「获得 X」，下面写「你遗失的那件找到了，在地上。还没带出：放进背包、撤离出去才算找回」。
4. 放进背包（满了就自己腾位），之后照常：撤离带出、托付，或者再败按普通损失。
5. 没拿就走、或这一趟结束了还在地上：这一趟算用掉一次，回到等追索；最后一次也没拿才到期。

## 规则落地

- **记录**（`P06LostPack.record_of`）补了 4B 要的字段：`remaining`（初始 = `chances`）、`active_run`、`charged_runs`，状态从 `waiting` 开始。状态：`waiting` → `active` → `recovered` / `expired`。终态留着给 P06-5 看，不挡下一份（`MetaState.has_lost_pack` 只认 waiting / active 和读不懂的）。行囊里的独一物只在 waiting / active 时算已有。
- **放置**（`P06Recovery.place`，在 `GameFlow.begin` 的出发存档点之前调）：
  - 只在开关开着、正式章节（不是教程）、记录读得懂且为 `waiting` 时走。
  - 地图快照每点一行：`reachable` = 从出生点沿路走得到，`placeable` = 类型是搜索、事件、随机、休息、岔路、战斗，不是出生点，没走过；`danger` = `MapNode.danger`。
  - 调 4A：`select_location(记录章节, 这一章, 记录 danger, rows, 1)`。异章 `other_chapter`、没地方放 `no_location`：不放、不扣。
  - 选中后调 4B `placed`，扣了才写：点的 `content["p06_pack"] = key`，记录改 `active`、`remaining - 1`、`active_run`、`charged_runs`。和出发存档一起提交；出发存档失败时，原有回滚把局外整份还原，这一局作废。
  - 读档（`continue_run`）不走 `begin`，不重放、不重扣；点上的键随远征存档走。
- **落地**（`state.arrived` → `GameFlow._p06_arrived` → `P06Recovery.on_arrive`）：
  - 点上的键 = 记录 key、记录 `active`、`active_run` = 这一趟，才落。
  - 原件 `ItemInstance.from_dict` 还原，换一个这一局的新编号，标 `state["p06_pack"]`，进这个点的地上；点上记 `p06_pack_out`，读档不再落第二件。
  - 旧索引（记录已终止或换了一份）走到点上也不给。
- **结算**（`P06Recovery.settle`，在 P06-3 选新行囊之前）：
  - 那件不在地上（棋盘、托付格、匣里）→ 4B `picked` → `recovered`。标记摘掉，那件按普通物品结算：撤离带出、托付回局外、再败照常损失，可能被选成新的一份（新 key）。
  - 还在地上 → 4B `left` → 有余次回 `waiting`，没有才 `expired`。地上那件是记录的副本，不是玩家的：去向记 `pack_left`，从未保护损失里拿掉，不会被选成新行囊。
  - `RunResult.recovery` 记 `picked` / `left`。
- 4B 卡里「满包仍为 noop」：落地不算取回，拿进背包才算，所以满包留在地上就是这一趟没取。

## 给 P06-5 的四种状态

| 状态 | 怎么到 | 测试 |
|---|---|---|
| 到期且永久损失 | 末次（`remaining` 0）放上、没取、这一趟结束 → `expired` | `run_left` |
| 仍可找回 | 第一败后 `waiting` 3 次；或放上没取 → `waiting` 2 次 | `run_place`、`run_left` |
| 已取回 | 拿进背包后撤离 / 托付再败 / 再败 → `recovered` | `run_pick_extract`、`run_pick_entrust`、`run_pick_defeat` |
| 待领 | 取回后托付再败：那件走托付，进局外（仓满进待置入棋盘，沿用原有） | `run_pick_entrust` |

机会归零但这一趟还能取时状态是 `active`，不是 `expired`（`run_left` 末次那一步）。

## 自测

| 范围 | 命令 | 结果 |
|---|---|---|
| 本卡 `tests/run/test_p06_recovery.gd` | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_recovery.gd` | 通过（放置与读档、异章 / 没地方放 / 开关关着不扣、取回撤离、取回再败、取回托付、没取与末次到期、次数表） |
| 全部 P06 套件 | 同上，`/test_p06_` | 7 个套件 759 项通过（含 4A 原测试；P06-3「再败」用例改成：旧记录保留，只记了这一趟的机会） |
| 相邻套件 | `test_game_flow`、`test_result*`、`test_unique_281`、`test_fonts_168`、`test_no_bare_text_226`、`test_map_screen*`、`test_sealed_items`、`test_fusion_reform_c`、`test_p04_formal_loop`、`test_theme` | 1244 项通过 |
| 全量 | `GODOT=/usr/local/bin/godot bash tools/test.sh --full` | `9d505ca00`：60663 项断言全过，444 个套件，SCRIPT ERROR 0，非预期 ERROR 0；退出 1，唯一原因是静态警告闸门上 main 原有的 `bake.gd` 3 条（#1364） |
| 静态检查 | `bash tools/warnings.sh` | 本分支新代码 0 条（只有 main 原有 `bake.gd` 3 条，修复在 #1364） |

**截图**：中英中号「原件落地」弹窗各一张，在 [evidence/2026-12-15-p06-4-recovery](../../reports/testing/evidence/2026-12-15-p06-4-recovery/)（960 宽 JPG）。工具直接把玩家放到那个点上，所以顶上还留着「挑一个出生点」的提示，正式走过去不会有。重放：`xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/recovery_shot.gd -- <目录> zh|en`。

## 没做和待定

- **4B 正式模块**：二线还没交出。交出后按代码 SHA 引入，`advance` 会自动改用它；本地版只覆盖卡上四种生效变化。
- **地图协会线索**（区域、方向、位置、附近风险、额外机会）：没做，先跑基础路线。图上也没有标记，玩家要走到那个点才知道。出发前「同章剩余追索次数」也还没显示。
- **出发存档失败的回滚**：沿用原有出发回滚（局外整份还原），没有单独造写入失败的用例。
- **再进同一章、选图**：一趟只进一章，选图不走 `begin`，没有单独测。
- **三档字号、真人实机**：只截了中英中号，待统一验证。
