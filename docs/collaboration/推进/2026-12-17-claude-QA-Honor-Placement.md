# QA-Honor-Placement r1 · 军功牌包外合法落点预览与放置一致（fix-06）

2026-12-17 · [原单](../qa/未解决区/QA-Honor-Placement.md) · [认领记录](../qa/工作中/fix-06/QA-Honor-Placement-r1.md) · 基线 #1724 `0bf939924` → `fix/QA-Honor-Placement-r1` → `collab/p07-l1-21-marcus-honor-run-r1`

## 原因

`DragLayer` 悬停预览、松手预检和框选整组用 `GridInventory.can_place_def(inst.def, …)`（只看定义：非包物要压在包上），实际松手用 `place → can_place_item(inst, …)`（随身之物走 `_pin_fits`，自带底板）。军功牌在盘内包外的空格因此预览红、实际放得下；判红后不调用候选落点提示，开关开着也缺预测。开关两档都红，问题在原预览判断，不在候选。

## 改动（代码 `97a4c1849`）

- `ui/inventory/drag_layer.gd` 三处（悬停、松手预检、整组 `_group_fits`）改用 `can_place_item(inst, origin, rot)`。普通物 `can_place_item` 直接走 `can_place_def(def, origin, rot, uid)`，结果不变；越界、占用、禁用格、顶替、附魔、合成分支不动。不单独给预览放宽权限。
- `tests/ui/test_p07_marcus_honor_run_flow.gd` 第 83 行：(6,4) 原预期「红、不写」改为合法并写「包内空格 9 → 9」。

## 自测

- 新增 `tests/ui/test_qa_honor_placement_ui.gd` 38 项，开关开、关各一遍：(3,2) → 小包 (3,1) 绿、空格 8；小包 → (3,2)、(6,4) 绿，开着写「包内空格 8 → 9」，关着不写，松手到位、空格 9；越界 (-1,1) 无绿色预览、牌留原处；匕首拖到包外 (6,4) 仍无绿色预览、不落进 (6,4)。
- `HOME=TMPDIR=/tmp/gho bash tools/test.sh --related qa_honor_placement marcus_honor`：2 套件 94 项 EXIT 0（[输出](../../reports/testing/evidence/2026-12-17-qa-honor-placement/tests_after.txt)）；还原 drag_layer 7/94 失败（[输出](../../reports/testing/evidence/2026-12-17-qa-honor-placement/tests_before_fix.txt)）。
- 回归：引用 DragLayer / 随身之物的 50 个套件 7764 项 EXIT 0，SCRIPT ERROR 0（[输出](../../reports/testing/evidence/2026-12-17-qa-honor-placement/regression_drag_50.txt)）。
- `bash tools/warnings.sh`：共 3 条，均为基线 `tools/field_kit/bake.gd`，无新增。

## 未测 · 待统一验证

全量 --full；取帧截图；借包同版 17 → 16 → 17、精英胜场 7 → 10、多格单件、纯盾（原单列为检验线补验）。
