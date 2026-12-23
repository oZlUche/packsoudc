# QA-Trial-Viewport · P3 r1 修复简报（fix-05）

2026-12-17 · [原单](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Trial-Viewport.md) · [检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-trial-view.md) · [认领记录](../qa/工作中/fix-05/QA-Trial-Viewport-P3-r1.md) · 分支 `fix/QA-Trial-Viewport-P3-r1` → PR 目标 `collab/p07-l2-17-andreus-combos-r1`（勿合并）

## 1. 原因

`StoneChip` 的最小宽由主题字体量出，主题字体一直设成粗体（Black）；但 `_draw` 普通态用常规字重（Medium）画、选中态才用粗体。多数字串粗体更宽，没事；「探 1」在常规字重下反而更宽：大字 23 号宋体 40、粗体 39，小字 32 对 31。内宽按粗体留，普通态末尾的「1」被 `draw_string` 的宽度上限截掉。

## 2. 修法

- `ui/widgets/stone_chip.gd`：新增 `_pick_measure_font()`，按当前字号比这段字在常规、粗体下的宽，主题字体设成宽的那款（一样宽用粗体，原有字串的宽不变）。`_dress` 调一次，并接 `minimum_size_changed`，改字、改字号后重挑；已是该字体就不再设，不会循环。
- 只改共享控件留宽，绘制不变；T08 本地 96 宽处理保留，试摆窗（P2）另单。
- 代码 + 用例 `128c3c3d9`。

## 3. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-17-qa-trial-viewport-p3/tests.txt)。新用例 `tests/ui/test_stone_chips.gd` `frame_chip_both_weights`：小、中、大三档下「探 1/2/3」「窗口」的内宽 ≥ 常规与粗体两者较大值，且不多留 1 像素以上；修前小档、大档「探 1」各失败 1 条。[观察脚本](../../reports/testing/evidence/2026-12-17-qa-trial-viewport-p3/chip_probe.gd.txt)（图形，根窗 900×850 关内容缩放）[修后输出](../../reports/testing/evidence/2026-12-17-qa-trial-viewport-p3/after-probe.txt)：三档 18 个签全部放得下，大档「探 1」总宽 77 → 78、内宽 40。

## 4. 未覆盖与交接

- 未逐页核其他在用页面；只会在常规字更宽的字串上加 1–2 像素宽。
- 接收人：检验线复测（建议照原单再看大字「探 1」普通态与选中态切换）。
