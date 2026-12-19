# 兵器铺分类与集市原尺寸陈列 · 2026-12-19

以 96a492609 的实机图为基线，Godot 4.7.2，1920 × 1080，设计视口 1778 × 1000。沿用满级临时测试档。货架尺寸独立于道具格径，固定摊位、散货和购买预览的非武器采用 InventoryView.CELL，每格 60 设计像素。武器仍按货位适配。未改变道具数据、价格或背包占格。

## 验证结果

- 兵器铺标题梁左侧单行七键。全部 65 件共 7 页，单手 18 件 2 页，双持 6 件 1 页，双手 17 件 2 页，长柄 10 件 1 页，远程 12 件 2 页，法杖 2 件 1 页。短兵归单手，弹药归远程。钟摆刃缺手数标签，按重型归双手。分类合并排序后核对完整货单。
- 从全部第七页切单手，翻到第二页再切双持。分类改变回第一页，单页隐藏页签。逐类核对翻页、刷新与返回全部。切换摊位清除分类。各固定摊的外框和余额牌未移动。
- 药铺纱布 60 × 60，苦艮根 60 × 120。甲胄铺塔盾合并上下两格。粮铺与杂货铺保持七列三行，价签按行高收紧。杂货铺因大件合并货位由四页增至五页，78 件依次为 16、18、20、21、3。散货摊仅缩放武器，按前后排大件净高调整位置。

## 复现及范围

```text
godot --rendering-method gl_compatibility --resolution 1920x1080 --audio-driver Dummy --fixed-fps 48 --quit-after 370 --script res://tools/field_kit/preview_market_review.gd -- <输出目录>
godot --headless --script res://tests/run_tests.gd -- test_market_qty_buy.gd test_loose_stall_layout.gd test_base_market_251.gd test_market_stalls_270.gd
```

4 套 270 项通过。满仓拒购为预期负向用例。早期高亮样式挤压文字，已改为不增加内边距的选中底色。探针已调整到满仓提示之前拍摄筛选过程。测试仍有控件锚点警告。检查以控件信号和实际矩形为准，未覆盖全部随机货盘、物理鼠标操作和其他语言字号。

本机证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/market-filter/after`，index.html 提供 20 组对照，60 个视图的原图均可解码。旧版来自 market-shelves/after。旧版无分类，筛选画面对照的是原货架商品所在页或代表页。
