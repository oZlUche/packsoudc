# P07-T04 自动重放（中、英各 20 步）

命令：`godot --headless --path . --script res://tools/p07/p07_trial_nature.gd -- --replay --lang=zh|en`

## zh

```

01 start
   ok  opens free: a draught of 10, a plain foe, graft, goal folded, nothing fought
   ok  shows the heal and the foe's blows
02 try
   ok  goal line opens, no result yet
03 fight_met
   1 秒 · 喝药 | 10 | 10 层 | 5 层 | 5 · 5
   第 1 秒这一笔：实回 10 · 【新生】 10 层 · 转出 5 · 对手实收 5
   对手【枯萎】：原样 120 · 你的选择 125
   结局：原样 打满 12 秒 · 你的选择 打满 12 秒
   met=true gaps=[]
   ok  restored 10 · 10 stacks · keep 5 · send 5 · the foe took 5; met
04 again
   ok  again: the same result
05 five
   1 秒 · 喝药 | 5 | 5 层 | 3 层 | 2 · 2
   第 1 秒这一笔：实回 5 · 【新生】 5 层 · 转出 2 · 对手实收 2
   对手【枯萎】：原样 120 · 你的选择 122
   结局：原样 打满 12 秒 · 你的选择 打满 12 秒
   met=true gaps=[]
   ok  5 stacks: keep 3, send 2, the foe took 2; met
06 fold
   ok  fold: result kept, no verdict
07 unfold
   ok  unfold: verdict back
08 guard
   1 秒 · 喝药 | 5 | 5 层 | 3 层 | 2 · 2
   第 1 秒这一笔：实回 5 · 【新生】 5 层 · 转出 2 · 对手实收 2
   【护佑】（10 秒）：原样 5 层换 2.5 护甲 · 你的选择 3 层换 1.5 护甲
   对手【枯萎】：原样 120 · 你的选择 122
   结局：原样 打满 12 秒 · 你的选择 打满 12 秒
   met=true gaps=[]
   ok  guard on both paths: 5 into 2.5 as is, 3 into 1.5 grafted; still met
09 harvest
   1 秒 · 喝药 | 5 | 5 层 | 3 层 | 2 · 2
   第 1 秒这一笔：实回 5 · 【新生】 5 层 · 转出 2 · 对手实收 2
   【收割】（10 秒）：原样收割 50 · 你的选择 51
   对手【枯萎】：原样 120 · 你的选择 122
   结局：原样 对手 12 秒倒下 · 你的选择 对手 12 秒倒下
   met=true gaps=[]
   ok  reaping 50 as is, 51 grafted; met
10 immune
   1 秒 · 喝药 | 5 | 5 层 | 3 层 | 2 · 0
   第 1 秒这一笔：实回 5 · 【新生】 5 层 · 转出 2 · 对手实收 0
   对手【枯萎】：原样 0 · 你的选择 0
   结局：原样 打满 12 秒 · 你的选择 打满 12 秒
   met=false gaps=["not_taken"]
   ok  immune: sent 2, the foe took 0; not met
11 hint_1
   ok  hint 1: the heal at 1 s restored 5, 5 stacks, the first with two
12 hint_2
   ok  hint 2: sent 2, took 0, the foe takes none, the foe can change; the choice unchanged
13 undo
   ok  undo: the reaping foe again, no result
14 keep
   1 秒 · 喝药 | 5 | 5 层 | 5 层 | —
   【收割】（10 秒）：原样收割 50 · 你的选择 50
   对手【枯萎】：原样 120 · 你的选择 120
   结局：原样 对手 12 秒倒下 · 你的选择 对手 12 秒倒下
   met=false gaps=["kept"]
   ok  keep: the original path, not met
15 one
   1 秒 · 喝药 | 1 | 1 层 | 1 层 | —
   对手【枯萎】：原样 120 · 你的选择 120
   结局：原样 打满 12 秒 · 你的选择 打满 12 秒
   met=false gaps=["one_stack"]
   ok  restored 1: one stack, the chance is kept; not met
16 full
   对手【枯萎】：原样 120 · 你的选择 120
   结局：原样 打满 12 秒 · 你的选择 打满 12 秒
   met=false gaps=["full"]
   ok  at full: restored 0, the rated 10 is no stack
17 twice
   1 秒 · 喝药 | 10 | 10 层 | 5 层 | 5 · 5
   3 秒 · 喝药 | 10 | 10 层 | 10 层 | —
   第 1 秒这一笔：实回 10 · 【新生】 10 层 · 转出 5 · 对手实收 5
   对手【枯萎】：原样 120 · 你的选择 125
   结局：原样 打满 12 秒 · 你的选择 打满 12 秒
   met=true gaps=[]
   ok  two draughts: the second keeps all 10, not grafted again; met
18 regen
   1.5 秒 · 回复 | 7.5 | 7 层 | 4 层 | 3 · 3
   2 秒 · 回复 | 2.5 | 3 层 | 3 层 | —
   2.5 秒 · 回复 | 2.5 | 2 层 | 2 层 | —
   3 秒 · 回复 | 2.5 | 3 层 | 3 层 | —
   第 1.5 秒这一笔：实回 7.5 · 【新生】 7 层 · 转出 3 · 对手实收 3
   对手【枯萎】：原样 120 · 你的选择 123
   结局：原样 打满 12 秒 · 你的选择 打满 12 秒
   met=true gaps=[]
   ok  regeneration: the 1.5 s beat restored 7.5, 7 stacks, keep 4 send 3; met
19 reset
   ok  reset: the heal's start, no undo, no result
20 back
   ok  back: closed, no result, focus back to the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 20 steps · 0 mismatches
```

## en

```

01 start
   ok  opens free: a draught of 10, a plain foe, graft, goal folded, nothing fought
   ok  shows the heal and the foe's blows
02 try
   ok  goal line opens, no result yet
03 fight_met
   1 s · draught | 10 | 10 | 5 | 5 · 5
   At 1 s: restored 10 · 【Rebirth】 10 · sent 5 · the foe took 5
   The foe's 【Wither】: original 120 · yours 125
   End: original full 12 s · yours full 12 s
   met=true gaps=[]
   ok  restored 10 · 10 stacks · keep 5 · send 5 · the foe took 5; met
04 again
   ok  again: the same result
05 five
   1 s · draught | 5 | 5 | 3 | 2 · 2
   At 1 s: restored 5 · 【Rebirth】 5 · sent 2 · the foe took 2
   The foe's 【Wither】: original 120 · yours 122
   End: original full 12 s · yours full 12 s
   met=true gaps=[]
   ok  5 stacks: keep 3, send 2, the foe took 2; met
06 fold
   ok  fold: result kept, no verdict
07 unfold
   ok  unfold: verdict back
08 guard
   1 s · draught | 5 | 5 | 3 | 2 · 2
   At 1 s: restored 5 · 【Rebirth】 5 · sent 2 · the foe took 2
   【Sheltering Bark】 (10 s): original 5 into 2.5 armour · yours 3 into 1.5 armour
   The foe's 【Wither】: original 120 · yours 122
   End: original full 12 s · yours full 12 s
   met=true gaps=[]
   ok  guard on both paths: 5 into 2.5 as is, 3 into 1.5 grafted; still met
09 harvest
   1 s · draught | 5 | 5 | 3 | 2 · 2
   At 1 s: restored 5 · 【Rebirth】 5 · sent 2 · the foe took 2
   【Reaping】 (10 s): reaping 50 as is · 51 yours
   The foe's 【Wither】: original 120 · yours 122
   End: original foe down at 12 s · yours foe down at 12 s
   met=true gaps=[]
   ok  reaping 50 as is, 51 grafted; met
10 immune
   1 s · draught | 5 | 5 | 3 | 2 · 0
   At 1 s: restored 5 · 【Rebirth】 5 · sent 2 · the foe took 0
   The foe's 【Wither】: original 0 · yours 0
   End: original full 12 s · yours full 12 s
   met=false gaps=["not_taken"]
   ok  immune: sent 2, the foe took 0; not met
11 hint_1
   ok  hint 1: the heal at 1 s restored 5, 5 stacks, the first with two
12 hint_2
   ok  hint 2: sent 2, took 0, the foe takes none, the foe can change; the choice unchanged
13 undo
   ok  undo: the reaping foe again, no result
14 keep
   1 s · draught | 5 | 5 | 5 | —
   【Reaping】 (10 s): reaping 50 as is · 50 yours
   The foe's 【Wither】: original 120 · yours 120
   End: original foe down at 12 s · yours foe down at 12 s
   met=false gaps=["kept"]
   ok  keep: the original path, not met
15 one
   1 s · draught | 1 | 1 | 1 | —
   The foe's 【Wither】: original 120 · yours 120
   End: original full 12 s · yours full 12 s
   met=false gaps=["one_stack"]
   ok  restored 1: one stack, the chance is kept; not met
16 full
   The foe's 【Wither】: original 120 · yours 120
   End: original full 12 s · yours full 12 s
   met=false gaps=["full"]
   ok  at full: restored 0, the rated 10 is no stack
17 twice
   1 s · draught | 10 | 10 | 5 | 5 · 5
   3 s · draught | 10 | 10 | 10 | —
   At 1 s: restored 10 · 【Rebirth】 10 · sent 5 · the foe took 5
   The foe's 【Wither】: original 120 · yours 125
   End: original full 12 s · yours full 12 s
   met=true gaps=[]
   ok  two draughts: the second keeps all 10, not grafted again; met
18 regen
   1.5 s · regen | 7.5 | 7 | 4 | 3 · 3
   2 s · regen | 2.5 | 3 | 3 | —
   2.5 s · regen | 2.5 | 2 | 2 | —
   3 s · regen | 2.5 | 3 | 3 | —
   At 1.5 s: restored 7.5 · 【Rebirth】 7 · sent 3 · the foe took 3
   The foe's 【Wither】: original 120 · yours 123
   End: original full 12 s · yours full 12 s
   met=true gaps=[]
   ok  regeneration: the 1.5 s beat restored 7.5, 7 stacks, keep 4 send 3; met
19 reset
   ok  reset: the heal's start, no undo, no result
20 back
   ok  back: closed, no result, focus back to the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 20 steps · 0 mismatches
```

