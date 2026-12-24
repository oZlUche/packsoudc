# QA-Craft-Order：标准制作存盘失败撤回后，仓库顺序没还原

- 记录：main `docs/collaboration/qa/未解决区/QA-Craft-Order.md`（b72776d17 提出）。
- 分支：`fix/QA-Craft-Order`，从 `collab/p05-3-gold`（`cdba50f43`）切出，PR 回 `collab/p05-3-gold`。
- 代码：`92d7785e1`。

## 原因

`GameFlow.standard_craft` 存盘失败时把扣掉的材料按原坐标放回仓库，物件状态对了，但 `GridInventory._items` 的插入顺序和 `placed_seq` 变了（放回去的排到最后、拿到新的序号）。
旧锻造接口不带 picks 时按 `items()` 顺序自动挑，于是失败一次后再锻，会改扣同价但不同的那一件（记录里的硬木板）。

## 改法

- `GridInventory.order_snapshot()` / `restore_order(snap)`：记下并还原 `_items` 顺序、每件 `placed_seq` 和 `place_seq`；快照后新进的件排在后面。
- `Warehouse.order_snapshot()` / `restore_order()`：逐页包一层。
- `GameFlow.standard_craft`：扣料前拍快照，失败撤回放回物件后还原顺序，再结束批次。成功路径不变。

## 测试

新套件 `tests/run/test_qa_craft_order.gd`（35 项）：

- run_three_groups：A 正常锻、B 失败一次再锻、C 失败 + 读档再锻，三组都剩下同样的两件（第 0、6 位）；B、C 的顺序、序号、磁盘内容与失败前一致。
- run_retry_and_explicit：失败后报价、资金不变，锁着的件不动；拿原报价马上重试扣第 3、5 位、手续费只收一次；显式 picks 走 slot:0 时剩 [0,5]；同一件卖一次后再卖拒绝。
- 换回旧 `game_flow.gd` 跑：3 项失败（顺序、B 剩件、B 磁盘），新代码 0 失败。

| 命令 | 结果 |
| --- | --- |
| `godot --headless --path . --script res://tests/run_tests.gd -- /test_qa_craft_order` | 35 通过，EXIT 0 |
| `... -- /test_p05_smithy_ui` | 113 通过，EXIT 0 |
| `bash tools/test.sh --full`（`92d7785e1`） | 62612 项 / 458 套件，SCRIPT ERROR 0，EXIT 0 |
| `bash tools/warnings.sh` | 共 0 条，EXIT 0 |

## 待统一验证

真机上触发存盘失败（磁盘满 / 只读）后再锻：没测，待统一验证。
