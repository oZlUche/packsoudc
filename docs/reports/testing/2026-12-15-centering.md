# 格内居中与十件参考图

基线 49d0b4c69。按 [美术规范](../../../tools/field_kit/README.md) 在原位置检查 29 件物品。延续上一轮的正视、俯视分类和占格。纯正视重绘蜜酒，纯俯视重绘纱布、秘制烤肉、御膳烤肉。烤肉块只平移。其余 24 件贴图不变。

同包样板原包边进入可用格区 11/120 格。对照右侧将包边外扩 12/120 格，保持格心与格距。该改动仅启用于 apothecary 样板。按 alpha ≥ 0.5 的像素测量 60 像素贴图，肉片左右上下留白由 8、9、18、18 变为 9、8、17、19。面积重心相对格心从 (-0.5,1.8) 移至 (0.5,0.8)。其他非对称器皿按视觉复核，未统一强制重心对齐。

## 复现

Windows Godot 4.7.2 Compatibility。预先建立输出目录。若要重切图，先运行 godot --headless -s tools/field_kit/bake_food.gd 覆盖 58 张贴图。

```sh
git archive -o baseline.zip 49d0b4c69 assets/items
unzip baseline.zip -d baseline
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/apothecary.tscn -- --before baseline/assets/items --proof <output_directory>
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/apothecary.tscn -- --references --proof <output_directory>
```

## 验证

- FOOD_BAKE_OK 58。APOTHECARY_OK=true items=29。REFERENCES_OK=true。左侧为基线贴图和包边，右侧为新版本。人工复核 80、60、48 像素与 10 件图鉴。
- TestCase 运行 test_food_eat_458 的 run_eat_once 与 run_fruit_drinks_roast，以及 test_item_art_201 的 run_manifest、run_variants、run_canvas、run_rotation。105 项检查，0 失败，0 跳过。
- 未观察到游戏缺陷或工具异常，无预期负向用例。未覆盖其他包型、正式游戏场景交互和全量回归。
- 本地证据 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/center 下的 angles-large.png、angles-small.png、references.png。