# 食物与药剂同包

基线 643050380，Windows Godot 4.7.2 Compatibility。美术分支重绘 10 件 remedy 和另归 reagent 的毒药瓶，保留原格形。使用文字生成两张母图，10 件治疗用品包括伤药、浓缩伤药、治愈药剂、万灵药、纱布、绷带卷、止血敷料、苦艮根、解毒包和解毒药囊。未调整任何道具数据或药水带。

对上述 11 件与上轮 18 件食物使用同一灰度干刷纹理，按 ID 固定取样。BRUSH_AMOUNT 为 0.12，表示 RGB 明暗增益最大上下浮动 12%，属于美术试验参数。保留透明度、轮廓和接触阴影。正式 PNG 已包含该效果。

## 复现

运行 tools/field_kit/apothecary.tscn，空格切换三档尺寸和同尺寸笔触对照。独立预览使用 GridInventory、ItemPainter 和样板亚麻包。第一行仅在重切时需要，会覆盖 58 张正式贴图。输出目录需事先建立。

```sh
godot --headless -s tools/field_kit/bake_food.gd
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/apothecary.tscn -- --proof <output_directory>
```

## 验证

- FOOD_BAKE_OK 58。APOTHECARY_OK=true items=29。核对 60 和 160 像素每格的贴图尺寸、29 件单包归属和 9×5 格覆盖。实机查看 80、60、48 像素以及同布局开关干刷效果。48 像素下色块和瓶形仍清晰，金翼万灵药较突出。
- TestCase 运行 test_food_eat_458 的 run_eat_once 与 run_fruit_drinks_roast，以及 test_item_art_201 的 run_manifest、run_variants、run_canvas、run_rotation。105 项检查，0 失败，0 跳过。
- 未发现游戏或测试工具异常，无预期负向用例。未覆盖完整局内流程、药效平衡、拖放交互与全量回归。
- 本地证据 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0 下的 apothecary.png、brush-pair.png、apothecary.log 和 medical_tests.log。