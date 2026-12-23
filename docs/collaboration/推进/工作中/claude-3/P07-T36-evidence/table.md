# P07-T36 · 定向表（`--table`）

可测提交 `8e812ae49`。命令：`godot --headless --path . --script res://tools/p07/p07_trial_soup.gd -- --table`


原样（n4，只持 06S1，不下锅）：{ "kinds": 3, "shield": 9, "open": 9, "ids": ["big_pumpkin", "red_berry_cluster", "mountain_pear"] }

| plan | soup | result |
|---|---|---|
| one | [] |  | gone [] | kept [] | kinds 3 ["big_pumpkin", "red_berry_cluster", "mountain_pear"] | plan 9 | open 9 | ready false | drank no | not_yet ["soup"] short 0 | agree |
| one | ["mountain_pear@natural", "red_berry_cluster"] |  | gone ["mountain_pear", "red_berry_cluster"] | kept [] | kinds 1 ["big_pumpkin"] | plan 3 | open 3 | ready true | drank yes | not_yet ["shield"] short 6 | agree |
| one | ["red_berry_cluster", "mountain_pear@natural"] |  | gone ["red_berry_cluster", "mountain_pear"] | kept [] | kinds 1 ["big_pumpkin"] | plan 3 | open 3 | ready true | drank yes | not_yet ["shield"] short 6 | agree |
| one | ["mountain_pear@natural", "big_pumpkin"] |  | gone ["mountain_pear", "big_pumpkin"] | kept [] | kinds 1 ["red_berry_cluster"] | plan 3 | open 3 | ready true | drank yes | not_yet ["shield"] short 6 | agree |
| one | ["red_berry_cluster", "big_pumpkin"] |  | gone ["red_berry_cluster", "big_pumpkin"] | kept [] | kinds 1 ["mountain_pear"] | plan 3 | open 3 | ready true | drank yes | not_yet ["shield"] short 6 | agree |
| one | ["mountain_pear@gift", "red_berry_cluster"] | why not_counted | no fight | kinds now 3 |
| keep | [] |  | gone [] | kept [] | kinds 3 ["big_pumpkin", "red_berry_cluster", "mountain_pear"] | plan 9 | open 9 | ready false | drank no | not_yet ["soup"] short 0 | agree |
| keep | ["mountain_pear@natural", "red_berry_cluster"] |  | gone ["mountain_pear", "red_berry_cluster"] | kept ["mountain_pear", "red_berry_cluster"] | kinds 3 ["big_pumpkin", "mountain_pear", "red_berry_cluster"] | plan 9 | open 9 | ready true | drank yes | met [] short 0 | agree |
| keep | ["red_berry_cluster", "mountain_pear@natural"] |  | gone ["red_berry_cluster", "mountain_pear"] | kept ["red_berry_cluster", "mountain_pear"] | kinds 3 ["big_pumpkin", "red_berry_cluster", "mountain_pear"] | plan 9 | open 9 | ready true | drank yes | met [] short 0 | agree |
| keep | ["mountain_pear@natural", "big_pumpkin"] |  | gone ["mountain_pear", "big_pumpkin"] | kept ["mountain_pear", "big_pumpkin"] | kinds 3 ["red_berry_cluster", "mountain_pear", "big_pumpkin"] | plan 9 | open 9 | ready true | drank yes | met [] short 0 | agree |
| keep | ["red_berry_cluster", "big_pumpkin"] |  | gone ["red_berry_cluster", "big_pumpkin"] | kept ["red_berry_cluster", "big_pumpkin"] | kinds 3 ["mountain_pear", "red_berry_cluster", "big_pumpkin"] | plan 9 | open 9 | ready true | drank yes | met [] short 0 | agree |
| keep | ["mountain_pear@gift", "red_berry_cluster"] | why not_counted | no fight | kinds now 3 |

A2（kit bare，固定敌；数值为定点，/ 10000）
| case | 06P1 | kinds | shield | max | pre | hit | took | after | hits | soup | soup_dead | mix | end | lows |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| half | false | 3 | 9 | 2200000 | 2200000 | 1190000 | 90000 | 1100000 | 1 | -1 | false | -1 | 1100000 | 0 |
| half | true | 3 | 9 | 2200000 | 2200000 | 1190000 | 90000 | 1100000 | 1 | -1 | false | -1 | 1100000 | 0 |
| below | false | 3 | 9 | 2200000 | 2200000 | 1310000 | 90000 | 980000 | 1 | 240000 | false | -1 | 1220000 | 1 |
| below | true | 3 | 9 | 2200000 | 2200000 | 1310000 | 90000 | 980000 | 1 | 240000 | false | 80000 | 1300000 | 1 |
| twice | false | 3 | 9 | 2200000 | 2200000 | 1310000 | 90000 | 980000 | 2 | 240000 | false | -1 | 820000 | 2 |
| twice | true | 3 | 9 | 2200000 | 2200000 | 1310000 | 90000 | 980000 | 2 | 240000 | false | 80000 | 900000 | 2 |
| full | false | 3 | 9 | 2200000 | 2200000 | 0 | 0 | 2200000 | 0 | -1 | false | -1 | 2200000 | 0 |
| full | true | 3 | 9 | 2200000 | 2200000 | 0 | 0 | 2200000 | 0 | -1 | false | -1 | 2200000 | 0 |
| lethal | false | 3 | 9 | 2200000 | 2200000 | 2400000 | 90000 | 0 | 1 | -1 | true | -1 | 0 | 1 |
| lethal | true | 3 | 9 | 2200000 | 2200000 | 2400000 | 90000 | 0 | 1 | -1 | true | -1 | 0 | 1 |

留籽名额先用尽：{ "eats": [5, 6], "soup": [4, 7], "eat_first": { "kept": ["red_berry_cluster", "mountain_pear"], "kinds": 3, "open": 9, "ready": true, "state": "met", "ids": ["black_bean", "red_berry_cluster", "mountain_pear"] }, "soup_first": { "kept": ["big_pumpkin", "black_bean"], "kinds": 4, "open": 12, "ready": true, "state": "met", "ids": ["red_berry_cluster", "mountain_pear", "black_bean", "big_pumpkin"] } }
