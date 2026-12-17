# P07-T16 A1 对照表

命令：`godot --headless --path . --script res://tools/p07/p07_trial_star.gd -- --table`（Godot 4.7.1，可测 SHA 见记录），退出码 0。

## Chances from the start (FULL, standard weights)

| seed | node | from | chances (real denominator) | not in the table |
|---|---|---|---|---|
| 20261216 | 1 | battle | event 2/7, search 2/7, chest 1/7, rest 1/7, shop 1/7 | battle: same |
| 20261216 | 6 | battle | event 2/6, search 2/6, chest 1/6, shop 1/6 | battle: same, rest: adjacent (9) |
| 20261217 | 1 | battle | event 2/7, search 2/7, chest 1/7, rest 1/7, shop 1/7 | battle: same |
| 20261217 | 6 | battle | event 2/6, search 2/6, chest 1/6, shop 1/6 | battle: same, rest: adjacent (9) |

## A1 rows

| row | seed | changes in order | drawn | want: first fight, uses left, shield, verdict | got | fight ref (base ref) | events |
|---|---|---|---|---|---|---|---|
| none | 20261216 | [] |  | [1, 2, 16, "early"] | [1, 2, 16, "early"] OK | 2 (2) | step 0→1; fight 1 first=true left 2 shield 16; step 1→5; step 5→10; step 10→11; fight 11 first=false left 2 shield 8 |
| only_6 | 20261216 | [6] | 6→search | [1, 1, 8, "early"] | [1, 1, 8, "early"] OK | 4 (2) | reveal 6 battle→search; apply 6 battle→search left 1; step 0→1; fight 1 first=true left 1 shield 8; step 1→5; step 5→10; step 10→11; fight 11 first=false left 1 shield 4 |
| only_1 | 20261216 | [1] | 1→rest | [11, 1, 8, "met"] | [11, 1, 8, "met"] OK | 8 (2) | reveal 1 battle→rest; apply 1 battle→rest left 1; step 0→1; arrive 1 (rest); step 1→5; step 5→10; step 10→11; fight 11 first=true left 1 shield 8 |
| both | 20261216 | [1, 6] | 1→rest, 6→search | [11, 0, 0, "short"] | [11, 0, 0, "short"] OK | 10 (2) | reveal 1 battle→rest; apply 1 battle→rest left 1; reveal 6 battle→search; apply 6 battle→search left 0; step 0→1; arrive 1 (rest); step 1→5; step 5→10; step 10→11; fight 11 first=true left 0 shield 0 |
| both_turned | 20261216 | [6, 1] | 1→rest, 6→search | [11, 0, 0, "short"] | [11, 0, 0, "short"] OK | 10 (2) | reveal 6 battle→search; apply 6 battle→search left 1; reveal 1 battle→rest; apply 1 battle→rest left 0; step 0→1; arrive 1 (rest); step 1→5; step 5→10; step 10→11; fight 11 first=true left 0 shield 0 |
| b_none | 20261217 | [] |  | [1, 2, 16, "early"] | [1, 2, 16, "early"] OK | 2 (2) | step 0→1; fight 1 first=true left 2 shield 16; step 1→5; step 5→10; step 10→11; fight 11 first=false left 2 shield 8 |
| b_only_6 | 20261217 | [6] | 6→event | [1, 1, 8, "early"] | [1, 1, 8, "early"] OK | 4 (2) | reveal 6 battle→event; apply 6 battle→event left 1; step 0→1; fight 1 first=true left 1 shield 8; step 1→5; step 5→10; step 10→11; fight 11 first=false left 1 shield 4 |
| b_only_1 | 20261217 | [1] | 1→shop | [11, 1, 8, "met"] | [11, 1, 8, "met"] OK | 8 (2) | reveal 1 battle→shop; apply 1 battle→shop left 1; step 0→1; arrive 1 (shop); step 1→5; step 5→10; step 10→11; fight 11 first=true left 1 shield 8 |
| b_both | 20261217 | [1, 6] | 1→shop, 6→event | [11, 0, 0, "short"] | [11, 0, 0, "short"] OK | 10 (2) | reveal 1 battle→shop; apply 1 battle→shop left 1; reveal 6 battle→event; apply 6 battle→event left 0; step 0→1; arrive 1 (shop); step 1→5; step 5→10; step 10→11; fight 11 first=true left 0 shield 0 |
| b_both_turned | 20261217 | [6, 1] | 1→shop, 6→event | [11, 0, 0, "short"] | [11, 0, 0, "short"] OK | 10 (2) | reveal 6 battle→event; apply 6 battle→event left 1; reveal 1 battle→shop; apply 1 battle→shop left 0; step 0→1; arrive 1 (shop); step 1→5; step 5→10; step 10→11; fight 11 first=true left 0 shield 0 |
TABLE OK · A1 10 rows · 0 mismatches
