# 质变选牌的背景和排版

作者 12-27：「A给信仰质变，B给非信仰，也就是角色的质变」。

| 选什么 | 背景 | 样图 |
|---|---|---|
| 信仰的质变 | 神殿正面，每张牌一个拱龛，两旁是所奉的神的神像 | [A](img/a-temple.jpg) |
| 信仰的质变，开局 | 走进殿内 | [A](img/a-temple.jpg) |
| 角色的质变 | 星空和星盘 | [B](img/b-stars.jpg) |
| 角色的质变，开局 | 一条星座线把牌串起来 | [B](img/b-stars.jpg) |
| 平时升级 | 石板，不变 | |

## 排版

- 同一屏每张牌一样大；牌名、分隔线、说明首行、数字、「现在」、层数各在同一高度。
- 三选一用大牌。开局超过 4 张用小牌，分两行，各行居中；超过 10 张再窄一档，照样两行。
- 说明长就缩字，不改牌的大小。缩到最小还放不下（大字号、英文），整批一起长高。

## 在哪里

- 背景 `ui/game/pick_backdrop.gd`，牌边和条幅 `ui/widgets/pick_card_trim.gd`，对齐 `LevelPickPanel._align`。
- 看图：`PACKSDC_PICKS=earth,gardener godot --path . -s res://tools/run_screens_shot.gd -- picks zh /tmp/out`
- 安德烈乌斯自己的开局牌（`p07_faithless_run_cards.gd`）另有排法，这次没动。
