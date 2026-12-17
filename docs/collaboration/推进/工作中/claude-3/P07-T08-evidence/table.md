# P07-T08 判题表（`--table`，headless，退出码 0）

持【暗记】与【探头】、普通偷袭；敌生命 200、敌首动 1.2 秒、己方 2.4 秒；目标：比直达多耗 ≤ 4、余血 ≤ 130、严格先动。foe/me 单位秒。

| map | route | steps | Peek | extra | Marks | insight | left | foe | me | verdict | gaps |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---|---|
| two_ways | ["A", "E"] | 2 | 0 | 0 | 1 | 1 | 130 | 1.6 | 2.4 | not_yet | late 16/24 |
| two_ways | ["A", 2, "E"] | 2 | 2 | 2 | 1 | 3 | 130 | 2.4 | 2.4 | not_yet | same 24/24 |
| two_ways | ["A", 3, "E"] | 2 | 3 | 3 | 1 | 4 | 130 | 2.8 | 2.4 | met |  |
| two_ways | ["A", "C", "B", 2, "E"] | 4 | 2 | 4 | 2 | 4 | 120 | 2.8 | 2.4 | met |  |
| two_ways | ["A", "C", "B", 3, "E"] | 4 | 3 | 5 | 2 | 5 | 120 | 3.2 | 2.4 | not_yet | budget 5/4 |
| two_ways | ["A", 3, "C", "B", "E"] | 4 | 3 | 5 | 2 | 5 | 120 | 3.2 | 2.4 | not_yet | budget 5/4 |
| dead_end | ["A", 3, "E"] | 2 | 3 | 3 | 1 | 4 | 130 | 2.8 | 2.4 | met |  |
| second_past | ["A", 3, "E"] | 2 | 3 | 3 | 1 | 4 | 130 | 2.8 | 2.4 | met |  |
| bad_entry | ["X", 3, "E"] | 2 | 3 | 3 | 0 | 3 | 140 | 2.4 | 2.4 | not_yet | left 140/130, same 24/24 |
| no_way | ["A", "E"] | | | | | | | | | refused not_next at E | |
