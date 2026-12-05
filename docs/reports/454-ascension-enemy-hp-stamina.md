# 454 进阶难度：敌人生命与耐力逐级加成

作者 2026-12-05：「给进阶难度增加敌人生命值和耐力的加成，每级递增系数，并在难度说明里写出来，参考暗黑破坏神的格式」；系数作者定「每级 +10%」。

## 规则

| 难度 | Ⅰ | Ⅱ | Ⅲ | Ⅳ | Ⅴ | Ⅵ | Ⅶ | Ⅷ | Ⅸ | Ⅹ | Ⅺ | Ⅻ |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 敌人生命 | +10% | +20% | +30% | +40% | +50% | +60% | +70% | +80% | +90% | +100% | +110% | +120% |
| 敌人耐力 | +10% | +20% | +30% | +40% | +50% | +60% | +70% | +80% | +90% | +100% | +110% | +120% |

- 每档写的是累计值（`enemy_hp_percent` / 新字段 `enemy_stamina_percent`），不连乘。
- 所有敌人都吃：普通、精英、首领、随机点 / 搜索遭遇现造的、寂灭的试炼、猎手。首领再乘 Ⅵ 起的「首领生命 +25%」；猎手再乘段内渐变。
- 「耐力」= 耐力上限和耐力回复一起乘（报告 390：只加生命不加耐力，敌人会先把耐力打空，反而变简单）。
- 有档案的章（教程、切片）不吃。

## 显示

开局屏难度纸最上面（各级挑战行之上）列这一级的累计数，蓝字（稀有度「稀有」的颜色，对应暗黑的魔法词缀蓝）、居中：

```
+60% 敌人生命
+60% 敌人耐力
```

只列总数，不在每一级重复写。〇级不列。

![Ⅵ](454-shots/affix_6.png)

![Ⅻ](454-shots/affix_12.png)

截图脚本：`tools/ascension_affix_shot.gd`。

## 代码

- `DifficultyDef.enemy_stamina_percent` / `enemy_stamina_mult()`；`RunState.enemy_stamina_mult()`；`NodeEvents.enemy_stamina_mult`。
- `EnemyKit.stamp_stamina` / `scale_stamina`（内容键 `stamina_mult`，编译完乘 baseline 的 `max_stamina` 与 `regen_stamina`）。
- `HunterSystem.hp_mult()` 多乘 `RunState.enemy_hp_mult()`。
- `ChallengeScroll.set_affixes`，`SetupScreen.affix_lines()`。
- 测试：`tests/run/test_ten_ascensions_320.gd`（耐力倍率、猎手）、`tests/run/test_difficulty_batch2_360.gd`（各档数据）、`tests/ui/test_setup_180.gd`（词缀）。

## 没做

没有跑胜率基准；Ⅻ 级敌人生命和耐力都是 2.2 倍，战斗会明显变长。要看各档实际胜率 / 战斗时长，可用 `tools/battle_length.py` 另跑。
