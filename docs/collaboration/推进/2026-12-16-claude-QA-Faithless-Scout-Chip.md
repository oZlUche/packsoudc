# QA-Faithless-Scout · L2-03 演练窗的选中态与键盘焦点（修复线）

2026-12-16 · 修复线 · 记录 [QA-Faithless-Scout](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Scout.md)，「#1552 补充证据与设计答复」第 3 条。

- 分支 `fix/QA-Faithless-Scout-Chip` → `collab/p07-l2-03-andreus-opener-r1`（基线 `5a88b34cc`）。
- 代码 `02c23f5ac`。
- 1V 探头窗口的同类修改在 #1552（`8b56a96f0`）。

## 问题

[#1548](https://github.com/oZlUche/packsoudc/pull/1548) `52c725325` 的大号重放里，中文第 04、10 帧和英文第 06、13 帧，选中的组、样本、做法签都是深底深字，难辨当前演练与样本。原因：石片签选中态的底图偏深，字色却沿用浅底用的深墨 `#2e2219`。签也拿不到键盘焦点。

## 改法（只在这个窗口）

- `P07AndreusOpenerWindow._chip`：选中态字色换成窗口的浅墨 `INK`，并打开焦点框。
  - 未选、悬停、不可用的字色不动。
- `StoneChip.focus_ring(color)` 是新开关，与 1V 修复里的一段完全相同。
  - 打开后签能拿键盘焦点，拿着时沿边画一道框。
  - 不打开就和原来一样：不拿焦点、不画框。
  - 全局石片主题不变，`add_theme_*` 计数没增加。
- 选样本、换组或换做法时左栏会重建。重建后焦点留在同一个签上。
- 重放工具点签前先给焦点（模拟键盘），截图里能看到焦点框。

## 结果

| 情况 | 结果 |
|---|---|
| 新测 `tests/ui/test_qa_andreus_chip_ui.gd`（中英） | 11 条通过 |
| 变异：不换浅字 / 重建后不还焦点 / 不开焦点框 | 2 / 4 / 6 条失败（[mutation.txt](evidence/2026-12-16-qa-faithless-scout-chip/mutation.txt)） |
| `andreus` 4 个套件；`test_theme`；`test_stone_chips` | 850、182、52 条通过（[suites.txt](evidence/2026-12-16-qa-faithless-scout-chip/suites.txt)） |
| 工具重放中英 | 17 步 0 不符（[replay_zh.txt](evidence/2026-12-16-qa-faithless-scout-chip/replay_zh.txt)、[replay_en.txt](evidence/2026-12-16-qa-faithless-scout-chip/replay_en.txt)） |

截图（大号，960 宽），对应原来有问题的四帧：
- 中文：[04](evidence/2026-12-16-qa-faithless-scout-chip/p07_l203_zh_large_04_a1_rush.jpg)、[10](evidence/2026-12-16-qa-faithless-scout-chip/p07_l203_zh_large_10_a2_between.jpg)
- 英文：[06](evidence/2026-12-16-qa-faithless-scout-chip/p07_l203_en_large_06_a2_hide.jpg)、[13](evidence/2026-12-16-qa-faithless-scout-chip/p07_l203_en_large_13_map_sides.jpg)

`check_scripts` 无解析错误，`warnings.sh` 只有基线 3 条，字表无缺字。

没做：
- 小号截图。
- 这个分支里自带的 1V 窗口副本没改，1V 的修改走 #1552。
- 没跑全量。
