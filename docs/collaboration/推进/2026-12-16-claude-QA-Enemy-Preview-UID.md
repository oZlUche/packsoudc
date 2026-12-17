# QA-Enemy-Preview-UID · r1 修复简报（fix-05）

2026-12-16 · [原单](../qa/未解决区/QA-Enemy-Preview-UID.md) · [认领记录](../qa/工作中/fix-05/QA-Enemy-Preview-UID-r1.md) · 分支 `fix/QA-Enemy-Preview-UID` → PR 目标 `main`（勿合并）

## 1. 基线核对

- 基线 main `86f7f1ef0`。两入口在 main 上都能触发，不依赖 #1640 候选：
  - 地图浮窗：`MapScreen` 悬停 → `NodeTooltip.text_for` → `TextTemplate.context_for` → `_enemy_into` → `EnemyKit.spec_of` → `board_of` → `ItemInstance.create`。只要节点有敌人且情报可见，`context_for` 每次都调，不看模板里用没用敌人占位符。
  - 旧摘要：`MapScreen.enemy_preview` → `EnemyKit.summary` → `spec_of` → 同上。
- 修前实测（同一用例只留不依赖新接口的两组，跑在 main 上，见证据 `before-main-86f7f1ef0.txt`）：种子 38，首次查看（浮窗 + 摘要各一次）编号从 1 到 33；再 20 次后到 673；全图每个点悬停一遍 +107。31 项断言 17 项失败。

## 2. 修法（#1640 裁定 B）

- `ItemInstance.create_preview(def, rot, n)`：编号 = `PREVIEW_UID_BASE`（`1 << 30`）+ n，不碰 `_next_uid`，也不倒拨。基数留在 32 位正数内，因为棋盘占用表 `GridInventory._occ` 是 `PackedInt32Array`；正数也避开战记、悬停里「uid ≤ 0 = 天生 / 无」的判断。`is_preview_uid` 供断言。`create` 与之共用 `_make`，正式路径行为不变。
- `EnemyKit.board_of(..., preview := false)`：预览时按摆放顺序从 1 给号，同盘唯一、顺序稳定；品质、朝向、充能、摆位照旧。`spec_of(..., preview := false)` 只把开关传给 `board_of`，编译和各项修正原样复用。
- 走预览的入口：`TextTemplate._enemy_into`（浮窗与一切事件文字里的敌人占位符）、`EnemyKit.summary`、`EnemyKit.unplaced_items`（数据自查）。
- 不改：真实战斗 `_fight`、战前 `pending_battle_spec/board`、尸体 `DropResolver.corpse_of`、掉落、存档，继续取正式编号。编译按 uid 升序收集参战件，预览与正式的相对顺序一致，读数相同。

## 3. 自测

| 命令（Godot 4.7.1，HOME/TMPDIR=/tmp/gepu） | 结果 |
|---|---|
| `bash tools/test.sh --focus test_qa_enemy_preview_uid`（修后 `420ae7f4a`） | 518 项通过；退出 1 仅因 main 已有的 168 字体缺字（`tools/field_kit/alchemy.gd` 奶酪俯），与本改动无关 |
| 同上，main `86f7f1ef0`（修前两组） | 31 项中 17 项失败 |
| `bash tools/test.sh --related test_enemy_pool test_map_screen_166 test_prebattle_no_drop_249 test_text_and_tooltips test_tooltip_193 test_qa_enemy_preview_uid enemy_placer test_save` | 3881 项 / 10 套件通过，0 SCRIPT ERROR；退出 1 同上字体项 |
| `bash tools/test.sh --full`（`420ae7f4a`） | 60374 项中 4 项失败，全是 main 已有的 168 字体缺「奶酪俯」；0 SCRIPT ERROR、0 非预期 ERROR；警告门 11 条 INTEGER_DIVISION 也是 main 已有（tools/field_kit）；退出 1。缺字由 fix-05 下一单 QA-Character-Glyphs 补 |

用例 `tests/run/test_qa_enemy_preview_uid.gd`：

1. 四个种子：看之前取基准；首次看、20 次再看、换点看后计数器不变；文字前后一致；`RunState.to_dict()`（存档、钱包、倒计时、随机流计数）不变；下一件真实物品拿到看之前的下一个编号。
2. 五个种子各至多四个敌人点：预览棋盘不推进编号，正式重建照旧推进件数个；预览编号都在独立区间、同盘唯一、再建一次编号与位置一样；同序逐件道具、位置、朝向、品质、state 相同；预览生命与 DPS 等于正式编译。
3. 全图每个点（含无敌人、看不清的点）悬停一遍不推进编号。

## 4. 未覆盖与交接

- 只驱动了 `NodeTooltip.text_for` 与 `EnemyKit.summary` 这两个地图屏调用的函数，没有开图形界面真悬停。
- 已清敌、增援撤销、改点后的内容仍走同一 `board_of`，未单列种子。
- #1640 候选 A2 两处（`p07_enemy_wealth.gd` 构造只读盘、`p07_enemy_wealth_pin.gd` 重画标题）先取正式号再写回旧值，应改用本入口（`EnemyKit.board_of(..., true, true)` / `spec_of(..., true)`）并去掉回拨；按原单要求不带进 main 修复，由候选所在开发线接线。
- 战前准备屏的敌盘显示（`pending_battle_board`）仍取正式编号，它是即将真打的一场，原单未列入；如需同样处理由检验线裁定。
- 接收人：检验线复测本单；L1-14 开发线（claude-1）接 A2 两处。
