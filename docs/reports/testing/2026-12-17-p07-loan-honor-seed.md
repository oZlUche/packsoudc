# P07 · 借包分层、换位拒绝与自然交件

2026-12-17 · 主 Codex 增量核验 · [前次范围](2026-12-17-p07-bags-honor-nature.md) · [退出码与日志摘录](evidence/2026-12-17-p07-loan-honor-seed/results.txt) · [交接答复](../../collaboration/推进/acceptance.md#three-routes)

三个新代码版本定向共 3667 项断言通过。只接收下列开发范围。逐一核过可测提交到交件头的差异，后续均只增补文档或证据。

| PR | 被测代码 → 交件头 | 执行筛选 | 断言 / 套件 / 退出码 |
|---|---|---|---|
| [L1-19 #1707](https://github.com/oZlUche/packsoudc/pull/1707) | [ec95e1589](https://github.com/oZlUche/packsoudc/commit/ec95e15890b720bd91100df5e87a5906c956b8c6) → 4bd2d9b4b | `/test_layering /test_bag_rack /test_fusion /test_p07_expedition_bags /test_no_bare_text /test_fonts` | 450 / 11 / 0 |
| [L2-20 #1711](https://github.com/oZlUche/packsoudc/pull/1711) | [5ada8dc2f](https://github.com/oZlUche/packsoudc/commit/5ada8dc2f6bd4870521a492617d1db53ba18f4e1) → 0b7604e86 | `/test_p07_marcus_honor_preview` | 2354 / 3 / 0 |
| [T04 #1709](https://github.com/oZlUche/packsoudc/pull/1709) | [59471f2f9](https://github.com/oZlUche/packsoudc/commit/59471f2f9f1fbe05d5f8ee6ffaf1564b21a1adc7) → 2388ce6ed | `/test_p07_trial_nature` | 863 / 2 / 0 |

## 亲测与复现

逐版隔离 HOME，指定 Godot 4.7.1.stable.official.a13da4feb。先 `godot --headless --import`，再 `godot --headless -s res://tests/run_tests.gd --` 接表内筛选。图形用 `PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/<工具>.gd -- <参数>`，Mesa llvmpipe。图像用于抽查，提交文本证据。

- **借包**。对比 a9bda04a7，借包标识下移到 ItemInstance，包架、合成、出售改读实例。覆盖分层、托底拒绝、出征失败重试、读回与强制撤离。图形跑 `p07_expedition_bags_trip_shot` 接 `<输出目录> zh`，5 帧，退出 0。抽看 3～5，撤离后 A 垫着短剑，入库后空借包收回，第二趟准备重新显示推荐盘。重复结算 trip-x 被拒为预期负例。
- **军功牌**。对比 d3e178106，顶部新增拒绝原因、调整英文胜场说明及回放核对。用 `godot --headless -s res://tools/p07/p07_marcus_honor_preview.gd -- --replay --lang=zh`，图形同工具接 `--replay --lang=en --shot=<输出目录>`。各 42 步零差异、退出 0。英文大字 41 帧，抽看 26、28、29 帧，越界、占用和同位给出不同原因，试摆回当前列。
- **自然**。对比 de8bc13c4，只改提示内局部变量及工具静态调用。用 `godot --headless -s res://tools/p07/p07_trial_nature.gd -- --replay --lang=zh`，20 步零差异、退出 0。沿用上次未变的窗口画面证据，未重跑整套图形。前次完全免疫仍扣新生的错误预期没有被修正，回放一致不能证明该规则正确。

## 待处理和缺口

- [QA 12](../../collaboration/qa/未解决区/QA-Faithless-Choice.md#loan-reason) 补借包托盘锁定与出售提示的代码证据，未亲测悬浮。 [QA 17](../../collaboration/qa/未解决区/QA-Nature-Graft.md#trial-labels) 补自然局面归属，免疫沿原单。只限制对应范围。
- 两次图形首启因 PATH 缺 xvfb-run 退出 127，加入现有 Xvfb 工具目录后重跑成功。部分退出日志含资源残留、着色器与 RID 警告，未见脚本错误，未判断清理根因。
- Claude 简报中的快速档与全量结果仅供参考，含退出 1 的运行。本轮没有做完整回归、正常步行撤离、P06 合流或实战换位验证。真人体验与实机仍待统一进行，未作阶段放行。
