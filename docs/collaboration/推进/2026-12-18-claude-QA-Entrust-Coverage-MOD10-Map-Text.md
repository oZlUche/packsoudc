# QA-Entrust-Coverage MOD-295 网格文本往返 r1（fix-03）

单：[decision-266-295](../qa/未解决区/QA-Entrust-Coverage.md#decision-266-295) MOD-295 P2；复现 [qa-266-295](../qa/未解决区/QA-Entrust-Coverage.md#qa-266-295)。
分支 `fix/QA-Entrust-Coverage-MOD10-Map-Text-r1` → `collab/mod-10-settle-r1`（基线 `c986f411a`，交件时目标头仍是它；#2250 不碰地图文件）。认领 `d85c81cb0`，代码 `a297814e9`。只改 `core/map/map_grid_text.gd`，不扩格式，不带入 #2221 / #2225。

## 原因

1. `render` 把同列跨多行的边整列写成 `|`，压过中间行的点（V）或弧（-）：读回丢点，或把弧格变成岔路口。
2. 出生点只能用 P 或占位规则（最外环每段第一个点）表示；编辑器把出生点指给非 P 点时，读回悄悄换回首点。

## 修复

- 弧画完再画竖边；中间格已有点、弧或别的 `|` 时，这条边写进已有的 `[links]`。
- `render` 写完按 `parse` 读回核对坐标、类型、危险值、边、出生点（`_verify`）。对不上返回空串，`MapGridText.render_error` 列出点位，比如「出生点 (1,0) 用网格文本表示不了（读回会变成 (0,0)）」。不改源图。
- 非法输入的静默略过按裁定另记建议，本 PR 不动。

## 测试

`tests/map/test_qa_map_text_295.gd` 39 项：
- 竖线三点连首尾：读回三点三边，中点仍是搜索，再导不变，JSON 重开相同，源图不改。
- 长边压在弧上：弧不断，没多出岔路口。
- 显式 P 往返；出生点指给搜索点时不输出，报出 (1,0)，源图出生点和类型都不变。
- chapter01：71 点 74 边，逐字节往返，JSON 重开相同，源文件哈希不变。

在原版上同一套件失败 10 / 35。8 个相关套件通过，变异 4/4 被抓到，警告 0。证据见 [evidence/2026-12-18-qa-entrust-coverage-mod10-map-text](../../reports/testing/evidence/2026-12-18-qa-entrust-coverage-mod10-map-text/)。

## 未测

- 编辑器界面上没有网格文本导出按钮，`render_error` 目前没有界面入口显示，只在调用方可见。是否要接到界面上由 Codex 定。
- 图形、真人、实机。
