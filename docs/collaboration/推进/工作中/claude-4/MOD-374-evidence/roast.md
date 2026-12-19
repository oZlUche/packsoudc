
# MOD-374 食材仓烤制逐件去向

## 五档 + 器官 + 同名三件，仓库宽裕

成品 `{"roast_meat_0":3,"roast_meat_1":1,"roast_meat_2":1,"roast_meat_3":1,"roast_meat_4":1}`；生肉离仓 7；仓库实收 7；编号用 7、空耗 0；与推算一致 true；原件不动 true

| UID | 原料 | 推算 | 实际 | 换位 |
| --- | --- | --- | --- | --- |
| 1 | game_meat | converted | converted |  |
| 2 | prime_game_meat | converted | converted |  |
| 3 | vulture_breast | converted | converted |  |
| 4 | vulture_breast_nature | converted | converted |  |
| 5 | mod374_gold_meat | converted | converted |  |
| 6 | game_meat | converted | converted |  |
| 7 | game_meat | converted | converted |  |
| 8 | wolf_heart | not_raw | kept |  |

## 三件，仓库只剩一格

成品 `{"roast_meat_0":1}`；生肉离仓 1；仓库实收 1；编号用 2、空耗 1；与推算一致 true；原件不动 true

| UID | 原料 | 推算 | 实际 | 换位 |
| --- | --- | --- | --- | --- |
| 1 | game_meat | converted | converted |  |
| 2 | prime_game_meat | stopped_full | kept | 是 |
| 3 | vulture_breast | after_stop | kept |  |

## 一件，仓库全满

成品 `{}`；生肉离仓 0；仓库实收 0；编号用 1、空耗 1；与推算一致 true；原件不动 true

| UID | 原料 | 推算 | 实际 | 换位 |
| --- | --- | --- | --- | --- |
| 1 | game_meat | stopped_full | kept |  |

