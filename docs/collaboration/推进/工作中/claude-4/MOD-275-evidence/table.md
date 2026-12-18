# MOD-275 劣化武器持有与胜后掉落

持有几率 0.01、掉落几率 0.20（free_mode 进阶 0）。工具：`tools/mod_275_lesser_armament.gd`。

| 组 | 对手 | 持有掷数 | 持有 | 原因 | 换下 | 拿掉 | 装备原样 | 掉落掷数 | 掉落 | 再来 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A 首领，掷中，掉 | core | 0.00 | duanshui_lesser | held | longsword | — | 是 | 0.00 | dropped | 读回 |
| B 首领，掷中，没掉 | core | 0.00 | duanshui_lesser | held | longsword | — | 是 | 0.99 | missed | 读回 |
| C 没掷中 | core | 0.50 | — | missed | — | — | 是 | 0.00 | not_held | 读回 |
| D 档 2 | hunter | 0.00 | — | low_strength | — | — | 是 | 0.00 | not_held | 读回 |
| E 档 3 | hunter | 0.00 | duanshui_lesser | held | longsword | — | 是 | 0.00 | dropped | 读回 |
| F 序章没档位 | core | 0.00 | — | low_strength | — | — | 是 | 0.00 | not_held | 读回 |
| G 只有杂件（同类缺失） | core | 0.00 | — | no_class | — | — | 是 | 0.00 | not_held | 读回 |
| H 短剑换断水（要腾位） | core | 0.00 | duanshui_lesser | held | shortsword | wolf_heart | 是 | 0.00 | dropped | 读回 |
| I 腾位仍失败（狼心必掉） | core | 0.00 | — | no_room | — | — | 是 | 0.00 | not_held | 读回 |
| J 精英（不在范围） | elite | 0.00 | — | out_of_scope | — | — | 是 | 0.00 | — | — |
