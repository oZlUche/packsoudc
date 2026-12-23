# QA-Trial-Viewport · P2 r1 修复简报（fix-05）

2026-12-17 · [原单](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Trial-Viewport.md) · [检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-trial-view.md) · [认领记录](../qa/工作中/fix-05/QA-Trial-Viewport-P2-r1.md) · 分支 `fix/QA-Trial-Viewport-P2-r1` → PR 目标 `collab/p07-l2-17-andreus-combos-r1`（勿合并）

## 1. 原因

`LayoutTrialWindow`（单盾试摆 `EarthTrialWindow` 的父类）按 1180×740 排版，靠子窗自带的内容缩放（`CONTENT_SCALE_MODE_CANVAS_ITEMS` + `content_scale_size`）缩到可用区里。嵌入子窗下，点击按 `get_final_transform`（900 宽时 0.716）换算，所以算出的中心点得到；画面却按原尺寸画，再被 846×530 的窗框裁掉。同一写法的 `P07AndreusCombosWindow`（三趟对照）与 `P07EarthConvertWindow`（大地转换演练）同样受影响，本地复现了三趟对照窗底部「重新开始 / 返回」看不见。

## 2. 修法

- 新共用 `ui/widgets/window_fit.gd` `WindowFit.popup(w, design, panel)`：窗关掉内容缩放；石板面板按设计尺寸排、自己带倍率（≤ 1，留边 0.94，按取整后的窗尺寸再算一次倍率保证装得下），再居中弹出。画面和点击都走面板自己的变换。
- 三个窗各留一个 `panel`（窗的第一块石板面板），去掉 `content_scale_*` 与全幅锚定，弹出改调 `WindowFit.popup`。窗尺寸与原来一致（900 宽 846×530，1600 宽 1180×740）。
- `InventoryView.cell_at_global` 改按 `get_global_transform().affine_inverse()` 换算：试摆窗拖放在 `window_input` 里拿窗坐标找格，面板缩放后原来的「减 global_position」会错格；不缩放时两者完全相等。
- 代码 + 用例 `8eff664c1`。

## 3. 自测

见 [results.txt](../../reports/testing/evidence/2026-12-17-qa-trial-viewport-p2/results.txt) 与 [tests.txt](../../reports/testing/evidence/2026-12-17-qa-trial-viewport-p2/tests.txt)。

- 图形核对（[after.gd.txt](../../reports/testing/evidence/2026-12-17-qa-trial-viewport-p2/after.gd.txt)，根窗 1600×950 / 900×950 / 900×850 × 中、大字）：42 条全过，含真实鼠标拖放落格、实点末列「天光」切换、实点底部「返回」关窗、三趟对照窗返回。修前用 [before.gd.txt](../../reports/testing/evidence/2026-12-17-qa-trial-viewport-p2/before.gd.txt) 复现裁切，截图 before-*.jpg / after-*.jpg。
- 新用例 `tests/ui/test_qa_trial_viewport.gd` 23 项：WindowFit 缩放与装得下、缩放面板里 `cell_at_global` 换回原格、三个窗都关内容缩放且面板按 1180×740 排。只还原窗与棋盘代码时 3 项失败并有 1 条 SCRIPT ERROR（窗没有 `panel`）。

## 4. 未覆盖与交接

- 无头跑子窗不真弹出（窗尺寸 1×1），用例里「在窗内」按 WindowFit 算出的窗尺寸判；真实尺寸由图形核对覆盖。
- 900 宽下底部按键随面板缩到 0.716，字小但完整可点；要不要在窄窗另排版属设计取舍，未改。
- 未核 T08 卡（它自己的 900 宽处理不在本分支）。
- 接收人：检验线复测（建议照原单 view.gd 再跑 900×950 中、大号，含拖放）。
