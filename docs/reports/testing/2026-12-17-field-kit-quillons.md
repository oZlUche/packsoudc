# 单手剑护手厚度、跨度与邻格试排

2026-12-17 · Godot 4.7.2 · codex/item-art-refresh · 基线 2a0786098

## 试排范围

保留帝国佩剑、秘银附魔长剑在游戏里的剑身、握柄、宝石及原数据。只在独立的 Godot 工具里取新绘的金银护手条带，用梯形映射调整根部和末段的粗细。上排以每格 80 像素标出实占格，下排用每格 60 像素的 InventoryView、四个旋转后的孤王行囊和 GridInventory 实际放置。工具隐藏两剑的默认绘制，再用 ItemPainter 和试验护手叠画。其余物品仍按游戏正常方式绘制。

- 长度对照保留 A 现版。B、C、D、E 统一用第 4 档厚度，跨度分别为 1.18、1.50、1.92、2.24 格。A 至 D 仍为一列四格。E 在临时复制的道具上给第三行左右各加一格，实占六格，视觉每侧仅伸进邻格约 0.62 格。
- 厚度对照固定 C 或 E 的跨度，根部由约 0.07 格增至 0.29 格。第 4 档根部 0.24 格、末段 0.17 格，按 60 像素一格约为 14 和 10 像素。参数为设计尺寸，实际边缘受描边与采样影响。

## 复现

在已导入的项目根目录执行，截图路径可替换为本地证据目录。使用带显示设备的 Godot 运行试排。

```sh
godot --rendering-method gl_compatibility --resolution 1352x864 --script res://tools/field_kit/quillons.gd -- --thickness --reverse profiles.png
godot --rendering-method gl_compatibility --resolution 1352x864 --script res://tools/field_kit/quillons.gd -- --reverse lengths.png
godot --rendering-method gl_compatibility --resolution 1352x864 --script res://tools/field_kit/quillons.gd -- tight.png
godot --rendering-method gl_compatibility --resolution 1352x864 --script res://tools/field_kit/quillons.gd -- --thickness --wide --reverse cross.png
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_board_art.gd
```

## 验证结果与边界

- 四次试排均正常退出。校验两剑实际占用格的归属、左侧放置金块的结果及余下道具件数。A 至 D 的 4×6 盘在两剑外还装下 15 件，E 装下 11 件。结论限于这组道具和顺序。
- 可读性风险来自试验画面。同向对齐时 B 至 D 的护手有重叠，反向错开时 C 的端头已接近金块，D 会挡住邻格道具。E 能分开两把剑，代价是多用四格。未发现正式游戏新增问题。
- 道具和棋盘贴图两套测试共 87 项断言通过，退出码 0。无头测试退出时记录了对象、资源和 RID 未释放的日志，未定位原因，不能据此认定由护手试排产生。最终截图运行无工具错误，无预期负向日志。未测实际鼠标拖拽、悬浮判定、所有朝向和完整游戏流程。未改动正式渲染、伤害、重量、存档或美术风格。
- 本地证据见 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/quillons/` 下的四张同名截图和 ret.log。截图与临时文件按项目约定不进仓库。
