# QA-Enemy-Preview-UID · r2 战前准备屏临时盘 修复简报（fix-05）

2026-12-17 · [原单](../qa/未解决区/QA-Enemy-Preview-UID.md) · [检验线复测](../../reports/testing/2026-12-17-qa-ten-write.md) · [认领记录](../qa/工作中/fix-05/QA-Enemy-Preview-UID-r2.md) · 分支 `fix/QA-Enemy-Preview-UID-r2` → PR 目标 `main`（勿合并）

## 1. 实例归属（按原单「战前准备屏边界」先核）

- `NodeEvents.pending_battle_board()` 每次调用都从 `pending_battle.content` 现建一块棋盘，不保存、不交给战斗；战前屏 `InventoryView.make(..., true)` 只看（「没登记进拖拽层」）。`pending_battle_spec()` 同样每次现编，只给属性签和自然神「交谈」判定读。`_can_fight()` 只判有无战斗单位。
- 真打：`start_pending_battle()` → `_fight()` 另行 `spec_of`；尸体 `DropResolver.corpse_of()` 另建；秒杀把自己编的 spec 记进 `last_battle`。都不复用上面三处的实例。
- 结论：属于「只是为显示临时重建」，按裁定沿用独立预览编号；首次真实创建在开战时照旧发生。

## 2. 修法（基线 main `60a02ca74`）

- `core/run/node_events.gd`：`pending_battle_board` → `board_of(..., true, true)`；`pending_battle_spec`、`_can_fight` → `spec_of(..., true)`。
- `ui/game/prebattle_screen.gd`：没有暂停战斗时的显示回退 `board_of(_content, ...)` 同样走预览。
- 不改：`_fight`、`smite_pending_battle`、尸体、掉落、存档。代码 `f5cf0bda6`。

## 3. 自测

| 命令（Godot 4.7.1，HOME/TMPDIR=/tmp/gr2） | 结果 |
|---|---|
| `bash tools/test.sh --related test_qa_enemy_preview_uid test_prebattle_no_drop_249 test_map_screen_166`（修后） | 731 项 / 3 套件通过，退出 0 |
| `--focus test_qa_enemy_preview_uid`，只还原两份代码（修前） | 554 项中 20 项失败：种子 38 点 2 连读三次 6 → 36（检验线报 6 → 21 为三次只读盘，这里另含三次读数），种子 7 点 2 9 → 57 等 |
| `bash tools/test.sh --full`（`f5cf0bda6`） | 60461 项 / 439 套件全部通过，0 SCRIPT ERROR、0 非预期 ERROR；退出 1 仅因 main 既有警告门 11 条 INTEGER_DIVISION（`tools/field_kit`） |

新用例 `run_prebattle_reads`（五个种子，暂停后走进相邻普通战点）：连读三次敌盘和读数不推进编号；敌盘全是预览编号、重读编号相同；读数生命和 DPS 等于正式编译；对照正式编译照旧占件数个编号；开战后正式编号照旧推进。

## 4. 未覆盖与交接

- 未开图形界面真进出战前屏，只驱动它调用的两个函数和真实开战。
- 取消（撤离、交谈后离开）不再建盘，故不单列。L1-14 钉住与候选接线不在本单。
- 接收人：检验线复测。
