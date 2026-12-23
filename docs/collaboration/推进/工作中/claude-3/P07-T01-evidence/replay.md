# P07-T01 中文自动重放（--replay --lang=zh）

```text
01 start
   ok  opens free: full armour, main = recommendation, no second, long, goal folded, nothing fought
   ok  shows armour now / max and recovery
02 try
   ok  goal line opens, no result yet
03 fight_single
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 护甲 100 → 90 | 6.0 秒 护甲 90 → 80
   chosen { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 护甲 100 → 90 | 6.0 秒 护甲 90 → 80
   met=false gaps=["no_second"]
   ok  main target alone: not met, gap = no second target
   ok  original: armour −20
04 hint_1
   ok  hint 1: armour and recovery have room
05 hint_2
   ok  hint 2: what can change = the second target; no choice changed
06 pick_regen
   ok  picking clears the result and the hints
07 fight_met
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 护甲 100 → 90 | 6.0 秒 护甲 90 → 80
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 3.0 秒 护甲 100 → 90 | 6.0 秒 恢复 10/秒 → 9/秒
   met=true gaps=[]
   ok  armour then recovery: met, armour −10, recovery −1/s
   ok  cost: armour 10 less than the original
08 again
   ok  again: the same result
09 swap_order
   original { "primary": "regen", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 恢复 10/秒 → 9/秒 | 6.0 秒 恢复 9/秒 → 8/秒
   chosen { "primary": "regen", "secondary": "armor", "split": true, "reason": "" }: 3.0 秒 恢复 10/秒 → 9/秒 | 6.0 秒 护甲 100 → 90
   met=true gaps=[]
   ok  recovery then armour: met as well
10 fold
   ok  fold: result kept, no verdict
11 unfold
   ok  unfold: verdict back
12 short
   original { "primary": "regen", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 恢复 10/秒 → 9/秒 | 没到
   chosen { "primary": "regen", "secondary": "armor", "split": true, "reason": "" }: 3.0 秒 恢复 10/秒 → 9/秒 | 没到
   met=false gaps=["short"]
   ok  short fight: stage 1 only, gap named
13 undo
   ok  undo: long again, no result
14 bare
   ok  no armour left: 0/100, old result gone
15 bare_fight
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 护甲 0 → 0（没有可少的） | 6.0 秒 护甲 0 → 0（没有可少的）
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 3.0 秒 护甲 0 → 0（没有可少的） | 6.0 秒 恢复 10/秒 → 9/秒
   met=false gaps=["empty_armor"]
   ok  eligible but nothing taken: not met, gap and hint say so
16 fade
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 护甲 100 → 90 | 6.0 秒 护甲 90 → 80
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 3.0 秒 护甲 100 → 90 | 6.0 秒 护甲 90 → 80（副标已不在，照原样）
   met=false gaps=["second_gone"]
   ok  second target gone: original increment, never both
17 pierce
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 2.1 秒 护甲 100 → 90 | 4.2 秒 护甲 90 → 80
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 2.1 秒 护甲 100 → 90 | 4.2 秒 恢复 10/秒 → 9/秒
   met=true gaps=[]
   ok  real fight with a piercer: met, marked real
18 armored
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 17.1 秒 护甲 0 → 0（没有可少的） | 19.8 秒 护甲 0 → 0（没有可少的）
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 17.1 秒 护甲 0 → 0（没有可少的） | 19.8 秒 恢复 10/秒 → 9/秒
   met=false gaps=["empty_armor"]
   ok  real fight with the axe: armour broken first, not met
19 reset
   ok  reset: sample start, no undo, no result
20 back
   ok  back: closed, no result, focus back to the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 20 steps · 0 mismatches
```

# 英文自动重放（--replay --lang=en）

```text
01 start
   ok  opens free: full armour, main = recommendation, no second, long, goal folded, nothing fought
   ok  shows armour now / max and recovery
02 try
   ok  goal line opens, no result yet
03 fight_single
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 s Armor 100 → 90 | 6.0 s Armor 90 → 80
   chosen { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 s Armor 100 → 90 | 6.0 s Armor 90 → 80
   met=false gaps=["no_second"]
   ok  main target alone: not met, gap = no second target
   ok  original: armour −20
04 hint_1
   ok  hint 1: armour and recovery have room
05 hint_2
   ok  hint 2: what can change = the second target; no choice changed
06 pick_regen
   ok  picking clears the result and the hints
07 fight_met
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 s Armor 100 → 90 | 6.0 s Armor 90 → 80
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 3.0 s Armor 100 → 90 | 6.0 s Recovery 10/s → 9/s
   met=true gaps=[]
   ok  armour then recovery: met, armour −10, recovery −1/s
   ok  cost: armour 10 less than the original
08 again
   ok  again: the same result
09 swap_order
   original { "primary": "regen", "secondary": "", "split": false, "reason": "no_split" }: 3.0 s Recovery 10/s → 9/s | 6.0 s Recovery 9/s → 8/s
   chosen { "primary": "regen", "secondary": "armor", "split": true, "reason": "" }: 3.0 s Recovery 10/s → 9/s | 6.0 s Armor 100 → 90
   met=true gaps=[]
   ok  recovery then armour: met as well
10 fold
   ok  fold: result kept, no verdict
11 unfold
   ok  unfold: verdict back
12 short
   original { "primary": "regen", "secondary": "", "split": false, "reason": "no_split" }: 3.0 s Recovery 10/s → 9/s | not reached
   chosen { "primary": "regen", "secondary": "armor", "split": true, "reason": "" }: 3.0 s Recovery 10/s → 9/s | not reached
   met=false gaps=["short"]
   ok  short fight: stage 1 only, gap named
13 undo
   ok  undo: long again, no result
14 bare
   ok  no armour left: 0/100, old result gone
15 bare_fight
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 s Armor 0 → 0 (nothing to take) | 6.0 s Armor 0 → 0 (nothing to take)
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 3.0 s Armor 0 → 0 (nothing to take) | 6.0 s Recovery 10/s → 9/s
   met=false gaps=["empty_armor"]
   ok  eligible but nothing taken: not met, gap and hint say so
16 fade
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 s Armor 100 → 90 | 6.0 s Armor 90 → 80
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 3.0 s Armor 100 → 90 | 6.0 s Armor 90 → 80 (second gone: original)
   met=false gaps=["second_gone"]
   ok  second target gone: original increment, never both
17 pierce
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 2.1 s Armor 100 → 90 | 4.2 s Armor 90 → 80
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 2.1 s Armor 100 → 90 | 4.2 s Recovery 10/s → 9/s
   met=true gaps=[]
   ok  real fight with a piercer: met, marked real
18 armored
   original { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 17.1 s Armor 0 → 0 (nothing to take) | 19.8 s Armor 0 → 0 (nothing to take)
   chosen { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 17.1 s Armor 0 → 0 (nothing to take) | 19.8 s Recovery 10/s → 9/s
   met=false gaps=["empty_armor"]
   ok  real fight with the axe: armour broken first, not met
19 reset
   ok  reset: sample start, no undo, no result
20 back
   ok  back: closed, no result, focus back to the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 20 steps · 0 mismatches
```
