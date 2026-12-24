# P07-T15 --table（Godot 4.7.1，`godot --headless --path . --script res://tools/p07/p07_trial_brutus.gd -- --table`，退出码 0）

weight = 这一动作的出发重量（取货、开战行为动作之后的重量）；step time = 这一步实际耗时；count = 抵达是否计入 03P2；cash = 存次兑现（cut = 抵扣 1）；shield = 开战后为实盾，之前为按当前重量的预览。

| way | act | refused | weight (leaves / after) | step time | count | cash | stored | gold | clock | shield | verdict | gaps |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 原样：在 C 取货 | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| 原样：在 C 取货 | step 2 |  | 31 | 1 | ok | none | 0 | 0 | 2 | 0 | preview | end, shield |
| 原样：在 C 取货 | step 3 |  | 31 | 1 | ok | none | 1 | 0 | 3 | 0 | preview | end, shield |
| 原样：在 C 取货 | pick c_crate |  | 52 |  |  |  | 1 | 0 | 3 | 16 | preview | end |
| 原样：在 C 取货 | step 4 |  | 52 | 1 | not_light | not_light | 1 | 0 | 4 | 16 | preview | time |
| 原样：在 C 取货 | fight |  | 52 |  |  |  | 1 | 0 | 4 | 16 | not_yet | time |
| 在 D 取货 | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| 在 D 取货 | step 2 |  | 31 | 1 | ok | none | 0 | 0 | 2 | 0 | preview | end, shield |
| 在 D 取货 | step 3 |  | 31 | 1 | ok | none | 1 | 0 | 3 | 0 | preview | end, shield |
| 在 D 取货 | step 4 |  | 31 | 0 | special | cut | 0 | 0 | 3 | 0 | preview | shield |
| 在 D 取货 | pick d_crate |  | 52 |  |  |  | 0 | 0 | 3 | 16 | preview |  |
| 在 D 取货 | fight |  | 52 |  |  |  | 0 | 0 | 3 | 16 | met |  |
| 不取货 | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| 不取货 | step 2 |  | 31 | 1 | ok | none | 0 | 0 | 2 | 0 | preview | end, shield |
| 不取货 | step 3 |  | 31 | 1 | ok | none | 1 | 0 | 3 | 0 | preview | end, shield |
| 不取货 | step 4 |  | 31 | 0 | special | cut | 0 | 0 | 3 | 0 | preview | shield |
| 不取货 | fight |  | 31 |  |  |  | 0 | 0 | 3 | 0 | not_yet | shield |
| D 货 20，在 D 取货 | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| D 货 20，在 D 取货 | step 2 |  | 31 | 1 | ok | none | 0 | 0 | 2 | 0 | preview | end, shield |
| D 货 20，在 D 取货 | step 3 |  | 31 | 1 | ok | none | 1 | 0 | 3 | 0 | preview | end, shield |
| D 货 20，在 D 取货 | step 4 |  | 31 | 0 | special | cut | 0 | 0 | 3 | 0 | preview | shield |
| D 货 20，在 D 取货 | pick d_crate |  | 51 |  |  |  | 0 | 0 | 3 | 8 | preview | shield |
| D 货 20，在 D 取货 | fight |  | 51 |  |  |  | 0 | 0 | 3 | 8 | not_yet | shield |
| D 货 22，在 D 取货 | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| D 货 22，在 D 取货 | step 2 |  | 31 | 1 | ok | none | 0 | 0 | 2 | 0 | preview | end, shield |
| D 货 22，在 D 取货 | step 3 |  | 31 | 1 | ok | none | 1 | 0 | 3 | 0 | preview | end, shield |
| D 货 22，在 D 取货 | step 4 |  | 31 | 0 | special | cut | 0 | 0 | 3 | 0 | preview | shield |
| D 货 22，在 D 取货 | pick d_crate |  | 53 |  |  |  | 0 | 0 | 3 | 16 | preview |  |
| D 货 22，在 D 取货 | fight |  | 53 |  |  |  | 0 | 0 | 3 | 16 | met |  |
| B 是商店（未满三点） | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| B 是商店（未满三点） | step 2 |  | 31 | 1 | special | none | 0 | 0 | 2 | 0 | preview | end, shield |
| B 是商店（未满三点） | step 3 |  | 31 | 1 | ok | none | 0 | 0 | 3 | 0 | preview | end, shield |
| B 是商店（未满三点） | step 4 |  | 31 | 1 | special | none | 0 | 0 | 4 | 0 | preview | time, shield |
| B 是商店（未满三点） | pick d_crate |  | 52 |  |  |  | 0 | 0 | 4 | 16 | preview | time |
| B 是商店（未满三点） | fight |  | 52 |  |  |  | 0 | 0 | 4 | 16 | not_yet | time |
| 身上 32（刚好半载） | step 1 |  | 32 | 1 | not_light | none | 0 | 0 | 1 | 8 | preview | end, shield |
| 身上 32（刚好半载） | step 2 |  | 32 | 1 | not_light | none | 0 | 0 | 2 | 8 | preview | end, shield |
| 身上 32（刚好半载） | step 3 |  | 32 | 1 | not_light | none | 0 | 0 | 3 | 8 | preview | end, shield |
| 身上 32（刚好半载） | step 4 |  | 32 | 1 | not_light | none | 0 | 0 | 4 | 8 | preview | time, shield |
| 身上 32（刚好半载） | pick d_crate |  | 53 |  |  |  | 0 | 0 | 4 | 16 | preview | time |
| 身上 32（刚好半载） | fight |  | 53 |  |  |  | 0 | 0 | 4 | 16 | not_yet | time |
| 折返 A、B | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| 折返 A、B | step 2 |  | 31 | 1 | ok | none | 0 | 0 | 2 | 0 | preview | end, shield |
| 折返 A、B | step 1 |  | 31 | 1 | seen | none | 0 | 0 | 3 | 0 | preview | end, shield |
| 折返 A、B | step 2 |  | 31 | 1 | seen | none | 0 | 0 | 4 | 0 | preview | end, time, shield |
| 折返 A、B | step 3 |  | 31 | 1 | ok | none | 1 | 0 | 5 | 0 | preview | end, time, shield |
| 折返 A、B | step 4 |  | 31 | 0 | special | cut | 0 | 0 | 5 | 0 | preview | time, shield |
| 折返 A、B | pick d_crate |  | 52 |  |  |  | 0 | 0 | 5 | 16 | preview | time |
| 折返 A、B | fight |  | 52 |  |  |  | 0 | 0 | 5 | 16 | not_yet | time |
| A→B 传送 | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| A→B 传送 | step 2 |  | 31 | 1 | not_walk | none | 0 | 0 | 2 | 0 | preview | end, shield |
| A→B 传送 | step 3 |  | 31 | 1 | ok | none | 0 | 0 | 3 | 0 | preview | end, shield |
| A→B 传送 | step 4 |  | 31 | 1 | special | none | 0 | 0 | 4 | 0 | preview | time, shield |
| A→B 传送 | pick d_crate |  | 52 |  |  |  | 0 | 0 | 4 | 16 | preview | time |
| A→B 传送 | fight |  | 52 |  |  |  | 0 | 0 | 4 | 16 | not_yet | time |
| C→D 免费 | step 1 |  | 31 | 1 | ok | none | 0 | 0 | 1 | 0 | preview | end, shield |
| C→D 免费 | step 2 |  | 31 | 1 | ok | none | 0 | 0 | 2 | 0 | preview | end, shield |
| C→D 免费 | step 3 |  | 31 | 1 | ok | none | 1 | 0 | 3 | 0 | preview | end, shield |
| C→D 免费 | step 4 |  | 31 | 0 | special | zero | 1 | 0 | 3 | 0 | preview | shield |
| C→D 免费 | pick d_crate |  | 52 |  |  |  | 1 | 0 | 3 | 16 | preview |  |
| C→D 免费 | fight |  | 52 |  |  |  | 1 | 0 | 3 | 16 | met |  |
| 长路 2，普通抵扣 | step 1 |  | 31 | 1 | ok | none | 0 | 3 | 1 | 0 | preview | end, shield |
| 长路 2，普通抵扣 | step 2 |  | 31 | 1 | ok | none | 0 | 3 | 2 | 0 | preview | end, shield |
| 长路 2，普通抵扣 | step 3 |  | 31 | 1 | ok | none | 1 | 3 | 3 | 0 | preview | end, shield |
| 长路 2，普通抵扣 | step 4 |  | 31 | 1 | special | cut | 0 | 3 | 4 | 0 | preview | shield |
| 长路 2，普通抵扣 | pick d_crate |  | 52 |  |  |  | 0 | 3 | 4 | 16 | preview |  |
| 长路 2，普通抵扣 | fight |  | 52 |  |  |  | 0 | 3 | 4 | 16 | met |  |
| 长路 2，疾走 | step 1 |  | 31 | 1 | ok | none | 0 | 3 | 1 | 0 | preview | end, shield |
| 长路 2，疾走 | step 2 |  | 31 | 1 | ok | none | 0 | 3 | 2 | 0 | preview | end, shield |
| 长路 2，疾走 | step 3 |  | 31 | 1 | ok | none | 1 | 3 | 3 | 0 | preview | end, shield |
| 长路 2，疾走 | arm |  |  |  |  |  | 1 | 3 | 3 | 0 | preview | end, shield |
| 长路 2，疾走 | step 4 |  | 31 | 1 | special | s2 | 1 | 0 | 4 | 0 | preview | shield |
| 长路 2，疾走 | pick d_crate |  | 52 |  |  |  | 1 | 0 | 4 | 16 | preview |  |
| 长路 2，疾走 | fight |  | 52 |  |  |  | 1 | 0 | 4 | 16 | met |  |
| 路 1，疾走 | step 1 |  | 31 | 1 | ok | none | 0 | 3 | 1 | 0 | preview | end, shield |
| 路 1，疾走 | step 2 |  | 31 | 1 | ok | none | 0 | 3 | 2 | 0 | preview | end, shield |
| 路 1，疾走 | step 3 |  | 31 | 1 | ok | none | 1 | 3 | 3 | 0 | preview | end, shield |
| 路 1，疾走 | arm |  |  |  |  |  | 1 | 3 | 3 | 0 | preview | end, shield |
| 路 1，疾走 | step 4 | no_gain |  |  |  |  | 1 | 3 | 3 | 0 | preview | end, shield |
| 长路 2，2 金疾走 | step 1 |  | 31 | 1 | ok | none | 0 | 2 | 1 | 0 | preview | end, shield |
| 长路 2，2 金疾走 | step 2 |  | 31 | 1 | ok | none | 0 | 2 | 2 | 0 | preview | end, shield |
| 长路 2，2 金疾走 | step 3 |  | 31 | 1 | ok | none | 1 | 2 | 3 | 0 | preview | end, shield |
| 长路 2，2 金疾走 | arm |  |  |  |  |  | 1 | 2 | 3 | 0 | preview | end, shield |
| 长路 2，2 金疾走 | step 4 | no_gold |  |  |  |  | 1 | 2 | 3 | 0 | preview | end, shield |
