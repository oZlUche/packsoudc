# 集市等格货架 · 2026-12-19

以 bcc5589d9 上一轮实机图为基线，Godot 4.7.2，1920 × 1080。首版固定摊位采用五列（后续见文末），同一货架每格等大，商品不再跨货位。非武器保持每个背包格 60 设计单位。散货摊保留原布局。

| 摊位 | 货格宽 × 高（设计单位） | 行数 | 页数 |
| --- | --- | --- | --- |
| 甲胄铺 | 204 × 338 | 2 | 1 |
| 药铺 | 156 × 216 | 2 | 1 |
| 粮铺 | 204 × 216 | 3 | 2 |
| 杂货铺 | 204 × 276 | 2 | 8 |
| 兵器铺全部 | 204 × 280 | 2 | 7 |
| 长柄 | 168 × 280 | 2 | 1 |

塔盾保持 180 × 240，单独占一货位。杂货铺由 5 页变为 8 页。长柄十件一页，筛选栏和余额牌位置不动。

## 复现及范围
```text
godot --rendering-method gl_compatibility --resolution 1920x1080 --audio-driver Dummy --fixed-fps 48 --quit-after 370 --script res://tools/field_kit/preview_market_review.gd -- <输出目录>
godot --headless --script res://tests/run_tests.gd -- test_market_qty_buy.gd test_loose_stall_layout.gd test_base_market_251.gd test_market_stalls_270.gd
```

- 布局问题。初版甲胄铺柜底贴近视口下沿，已按最高柜体统一上移固定摊位。复测 41 次场景检查，固定货架检查底座、格子等大、商品和价签边界。四套测试通过 287 项断言。
- 预期负向用例。满仓购买纱布和花岗石臼均提示放不下，余额保持 2840。
- 工具与范围。测试日志有 Control 锚点警告，未见脚本错误。未覆盖其他分辨率、其他语言和人工鼠标操作。
- 本地实机证据。运行目录 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/market-uniform/after`，对比页 index.html 读取同目录及 ../../market-filter/after 的截图，8 组共 24 个视图均已加载验证。

## 复测 · 按货架宽度决定列数

基线 3332c668a。两侧各留 40，柜内可用宽度 1020。用价签、商品和留白需要的最小宽度求最多整列数，余宽均分。按整摊货单计算，翻页时格宽稳定。满级药铺 8 × 1，每格 127.5 × 216，长柄 6 × 2，每格 170 × 280。其余固定摊位仍为五列。杂货铺保持八页。

沿用上方命令。四套 289 项断言通过，实机检查 41 个场景，新增柜内同宽校验。满仓拒购为预期行为，锚点警告及未覆盖范围同上。七列试排让一件药品单独落在第二排，最终八列同排。对比目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/market-columns/after`，index.html 对照上一轮 market-uniform/after。
