# P07-T13 --table（Godot 4.7.1，`godot --headless --path . --script res://tools/p07/p07_trial_seed.gd -- --table`，退出码 0）

| case | step | piece | source | refused | seeds | kinds | shield (real fight) | verdict | gaps |
|---|---|---|---|---|---|---|---|---|---|
| 06P2 红果串→亲采山梨 | 5 | red_berry_cluster | natural |  | red_berry_cluster | big_pumpkin, mountain_pear, red_berry_cluster | 9 (9) | not_yet | two, seeds |
| 06P2 红果串→亲采山梨 | 6 | mountain_pear | natural |  | red_berry_cluster, mountain_pear | big_pumpkin, red_berry_cluster, mountain_pear | 9 (9) | met |  |
| 06P2 亲采山梨→红果串 | 6 | mountain_pear | natural |  | mountain_pear | big_pumpkin, red_berry_cluster, mountain_pear | 9 (9) | not_yet | two, seeds |
| 06P2 亲采山梨→红果串 | 5 | red_berry_cluster | natural |  | mountain_pear, red_berry_cluster | big_pumpkin, mountain_pear, red_berry_cluster | 9 (9) | met |  |
| 无牌 红果串→亲采山梨 | 5 | red_berry_cluster | natural |  |  | big_pumpkin, mountain_pear | 6 (6) | not_yet | two, seeds, shield |
| 无牌 红果串→亲采山梨 | 6 | mountain_pear | natural |  |  | big_pumpkin | 3 (3) | not_yet | seeds, shield |
| 06P2 红果串→赠送山梨 | 5 | red_berry_cluster | natural |  | red_berry_cluster | big_pumpkin, mountain_pear, red_berry_cluster | 9 (9) | not_yet | two, seeds |
| 06P2 红果串→赠送山梨 | 3 | mountain_pear | gift |  | red_berry_cluster | big_pumpkin, mountain_pear, red_berry_cluster | 9 (9) | not_yet | two, seeds |
| 06P2 大南瓜 | 4 | big_pumpkin | natural | not_edible |  | big_pumpkin, red_berry_cluster, mountain_pear | 9 (9) | none | two, seeds |
| 06P2 同一份两次 | 5 | red_berry_cluster | natural |  | red_berry_cluster | big_pumpkin, mountain_pear, red_berry_cluster | 9 (9) | not_yet | two, seeds |
| 06P2 同一份两次 | 5 | red_berry_cluster | natural | gone | red_berry_cluster | big_pumpkin, mountain_pear, red_berry_cluster | 9 (9) | not_yet | two, seeds |
| 06P2 两籽后再搜 n3 吃蜜瓜 | 5 | red_berry_cluster | natural |  | red_berry_cluster | big_pumpkin, mountain_pear, red_berry_cluster | 9 (9) | not_yet | two, seeds |
| 06P2 两籽后再搜 n3 吃蜜瓜 | 6 | mountain_pear | natural |  | red_berry_cluster, mountain_pear | big_pumpkin, red_berry_cluster, mountain_pear | 9 (9) | met |  |
| 06P2 两籽后再搜 n3 吃蜜瓜 | n3 |  |  |  | red_berry_cluster, mountain_pear | big_pumpkin, mountain_yam, long_scallion, honeydew | 12 (12) | met |  |
| 06P2 两籽后再搜 n3 吃蜜瓜 | 9 | honeydew | natural |  | red_berry_cluster, mountain_pear | big_pumpkin, mountain_yam, long_scallion, red_berry_cluster | 12 (12) | met |  |
| 06P2 再搜 n2（三份黑豆） | n2 |  |  |  |  | big_pumpkin, red_berry_cluster, mountain_pear, black_bean | 12 (12) | none | two, seeds |
| 06P2 两籽后换章 | 5 | red_berry_cluster | natural |  | red_berry_cluster | big_pumpkin, mountain_pear, red_berry_cluster | 9 (9) | not_yet | two, seeds |
| 06P2 两籽后换章 | 6 | mountain_pear | natural |  | red_berry_cluster, mountain_pear | big_pumpkin, red_berry_cluster, mountain_pear | 9 (9) | met |  |
| 06P2 两籽后换章 | end |  |  |  |  |  | 0 (0) | not_yet | two, seeds, pumpkin, shield |
