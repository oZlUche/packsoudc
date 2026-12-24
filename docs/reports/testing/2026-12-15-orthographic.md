# 食物与药剂观察方向复核

基线 ea74b60a4。按 [道具美术规范](../../../tools/field_kit/README.md) 分类验收。固定 9×5 亚麻包、位置、占格、12% 干刷与接触阴影。重绘包含轮廓和装饰变化，不能把所有观感差异都归于视角。未修改玩法和道具数据。

| 处理 | 方向 | 道具 |
|---|---|---|
| 重绘 6 件 | 纯正视 | 伤药、浓缩伤药、封泥酒坛、蜜酒、止血敷料、蜜饯 |
| 重绘 11 件 | 纯俯视 | 烤肉块、烤肉排、香烤肉排、秘制烤肉、御膳烤肉、口粮、纱布、绷带卷、苦艮根、果干、腌肉干 |
| 保留 9 件 | 正视 | 麦酒、果酒、熏鱼、烈酒、毒药瓶、治愈药剂、万灵药、解毒包、解毒药囊 |
| 保留 3 件 | 俯视 | 炖肉、野菜汤、行军军粮 |

## 复现

Windows Godot 4.7.2 Compatibility。预先建立输出目录，在项目根目录执行。可选重切命令 godot --headless -s tools/field_kit/bake_food.gd 会覆盖当前 58 张贴图。基线目录须含 @2x 子目录。空格切换对照尺寸。

```sh
git archive -o baseline.zip ea74b60a4 assets/items
unzip baseline.zip -d baseline
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/apothecary.tscn -- --before baseline/assets/items --proof <output_directory>
```

## 验证

- FOOD_BAKE_OK 58。仅 17 件的双分辨率 PNG 有变化。APOTHECARY_OK=true items=29。核对贴图尺寸、同包归属与占格。左侧为基线 PNG，右侧走当前 ItemPainter。检查 80、60、48 像素视图。新版药罐去掉可见盖顶，蜜饯与苦艮根竖直，御膳改为圆盘俯视切片。小尺寸纱布折角仍可能与纸张混淆。
- TestCase 运行 test_food_eat_458 的 run_eat_once 与 run_fruit_drinks_roast，以及 test_item_art_201 的 run_manifest、run_variants、run_canvas、run_rotation。105 项检查，0 失败，0 跳过。
- 未观察到游戏缺陷或工具异常，无预期负向用例。观察方向人工验收，未覆盖正式流程、拖放交互和全量回归。
- 截图和日志存于 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0 下的 angles-large.png、angles-small.png、anglestest.log 和 ortho_final_tests.log。