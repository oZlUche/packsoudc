# 食物简化与份量实验

基线 e6b506a6f。仅在 codex/item-art-refresh 试用。18 件食物全部以文字重绘，替换 60 和 160 像素每格的贴图。以大色块、轮廓和一处食材特征表达身份。其他 13 件食物及普通烤肉维持原占格。武器、棋盘格宽、烤制配方、名称、稀有度与属性均未改动。

## 数据改动

data/items 下只改下表后四个 ID 的 .tres 中 ItemShape.cells。横向两格新增 (1,0)，整盘另加 (0,1)、(1,1)。整体回退时应同步还原贴图与格形。

| ID | 图像 | 原占格 | 试用 | 生命上限 | 体力上限 | 基准步数 |
|---|---|---|---|---|---|---|
| roast_meat_0 | 烤肉薄片 | 1×1 | 1×1 | 15 | 40 | 6 |
| roast_meat_1 | 带骨肋排 | 1×1 | 2×1 | 30 | 70 | 7 |
| roast_meat_2 | 黄油香草排 | 1×1 | 2×1 | 50 | 110 | 8 |
| roast_meat_3 | 蜜汁脆皮肉 | 1×1 | 2×1 | 80 | 160 | 9 |
| roast_meat_4 | 整份烤肉 | 1×1 | 2×2 | 120 | 230 | 10 |

五件合计从 5 格变成 11 格。进食后释放占格，实际持续步数有随机浮动。携带两份秘制烤肉与一份御膳烤肉都占四格，前者同时吃下可以叠加属性。需要后续平衡验证。篝火烤制仍会尝试原位、其他空位、落地。旧存档的相邻物品可能与扩大后的占格冲突，本分支请用新测试局。

## 验证

Windows Godot 4.7.2 Compatibility，1600×1000。可选重切命令 godot --headless -s tools/field_kit/bake_food.gd 会覆盖 36 张贴图。运行 godot --headless --import 后执行下列命令，输出目录需存在。此版预览替代旧的 --roasts 和 --originals 入口，历史对照可用基线版本复现。

```sh
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/food.tscn -- --proof <output_directory>
```

- FOOD_BAKE_OK 36，FOOD_PROOF_OK=true。左列用上版母图复原，中列为新图旧格，右列由 ItemPainter 读分支数据。两行分别为 60 与 48 像素。检查双档纹理尺寸和 8×4 布局，右列占 31 格，无重叠或越界。
- TestCase 依次运行 test_food_eat_458 的 run_eat_once、run_fruit_drinks_roast，以及 test_item_art_201 的 run_manifest、run_variants、run_canvas、run_rotation。105 项检查，0 失败，0 跳过。
- 工具问题为预览脚本循环变量类型推断失败，补充 int 后复测通过。未观察到游戏缺陷，无预期负向日志。未覆盖存档迁移、满包各档烤制、经济平衡与全量回归。
- 本地证据 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/portions.png 与 portion_tests.log。