# 分摊位货架与散货独立缩放 · 2026-12-19

以 b39218006 的上一轮同种子实机图为基线。Godot 4.7.2，1920 × 1080，设计视口 1778 × 1000。仅调整陈列，未改道具占格、价格与库存。

| 场景 | 验证结果 |
| --- | --- |
| 兵器铺 | 5 × 2 替代 7 × 3。65 件按原顺序从四页变七页，前六页各十件，末页五件。核对完整货单，无重复或遗漏。旧第三页的铁矛、戟、钢枪在新第五页，显示区域均为 30 × 180 设计像素。破城矛在第六页，为 22 × 176。七页商品和价签矩形无交叠。 |
| 三级散货 | 同批八件。按各货位的宽高独立限制格径，保留前后排透视。祖母绿恢复到 72 × 72，碎骨重锤 186 × 93。检查锁定、已售、满仓等状态，商品、价签与周围操作区无相交。 |
| 其他摊位 | 甲胄铺九件、药铺八件各用一页 5 × 2。两铺货单超过十件时恢复常规格。粮铺与杂货铺保持 7 × 3。货架外框和余额牌未移位。药铺小物相对其他摊位偏大。 |

## 复现及范围

```text
godot --rendering-method gl_compatibility --resolution 1920x1080 --audio-driver Dummy --fixed-fps 48 --quit-after 260 --script res://tools/field_kit/preview_market_review.gd -- <输出目录>
godot --headless --script res://tests/run_tests.gd -- test_market_qty_buy.gd test_loose_stall_layout.gd test_base_market_251.gd test_market_stalls_270.gd
```

4 套 238 项通过。满仓拒购属于预期负向场景，未扣款。测试仍有控件锚点警告。截图由临时档直接驱动控件，未遍历全部随机货盘、其他语言和字号或物理鼠标操作。页码发生变化，对比按共同商品配对，部分页仅有部分商品相同。

本机证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/market-shelves/after`，index.html 提供 17 组前后对比。已检查 51 个视图的原图分辨率和解码。旧版原图位于同一可视化根目录下的 market-review/after。
