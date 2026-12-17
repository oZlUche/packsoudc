# P07-T06 重放记录（headless，Godot 4.7.1）

命令：`godot --headless --path . --script res://tools/p07/p07_trial_picker.gd -- --replay --lang=zh|en`，退出码 0。

## zh

```
STEP 01 open
   ok  picker on show: one row (the two-shield goal), nothing unfolded, nothing opened, focus on the row
STEP 02 pick
   ok  select only unfolds the explanation (known conditions, "Try it"); nothing opened
STEP 03 try_1
   ok  "Try it" opens the free two-shield trial (free only), the picker steps aside
   ok  fresh draft: start layout, original rule, goal folded, its own "Try a goal" key there
   ok  a second "Try it" returns the same trial (only one opens)
STEP 04 esc
   ok  Esc: back on the picker, same row unfolded, the trial's sandbox released
   ok  focus on that row's "Try it"
STEP 05 try_2
   ok  second time: a new trial, start layout again (nothing kept)
STEP 06 move
   ok  in the trial: shield A moved to (1,2), the goal opened (the trial's own question)
   ok  nothing counted as a discovery
STEP 07 back
   ok  Back: picker again on the same row, trial released, the picker did not end
STEP 08 try_3
   ok  third time: fresh again (goal folded, start layout)
STEP 09 close_all
   ok  the trial's title-bar close ends the whole group once; the picker does not come back
   ok  focus back on the page key that opened the picker
STEP 10 reopen
   ok  open again: a new picker, nothing unfolded (a fresh start)
STEP 11 leave
   ok  Esc on the picker: it goes (back), focus on the page key, nothing opened
   ok  save state untouched (meta)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 11 steps · 0 mismatches
```

## en

```
STEP 01 open
   ok  picker on show: one row (the two-shield goal), nothing unfolded, nothing opened, focus on the row
STEP 02 pick
   ok  select only unfolds the explanation (known conditions, "Try it"); nothing opened
STEP 03 try_1
   ok  "Try it" opens the free two-shield trial (free only), the picker steps aside
   ok  fresh draft: start layout, original rule, goal folded, its own "Try a goal" key there
   ok  a second "Try it" returns the same trial (only one opens)
STEP 04 esc
   ok  Esc: back on the picker, same row unfolded, the trial's sandbox released
   ok  focus on that row's "Try it"
STEP 05 try_2
   ok  second time: a new trial, start layout again (nothing kept)
STEP 06 move
   ok  in the trial: shield A moved to (1,2), the goal opened (the trial's own question)
   ok  nothing counted as a discovery
STEP 07 back
   ok  Back: picker again on the same row, trial released, the picker did not end
STEP 08 try_3
   ok  third time: fresh again (goal folded, start layout)
STEP 09 close_all
   ok  the trial's title-bar close ends the whole group once; the picker does not come back
   ok  focus back on the page key that opened the picker
STEP 10 reopen
   ok  open again: a new picker, nothing unfolded (a fresh start)
STEP 11 leave
   ok  Esc on the picker: it goes (back), focus on the page key, nothing opened
   ok  save state untouched (meta)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 11 steps · 0 mismatches
```

## 原双盾重放（1O，未改）

- zh：`tools/p07/earth_challenge.gd -- --replay --lang=zh` → REPLAY OK · 22 steps · 0 mismatches，退出码 0
- en：`tools/p07/earth_challenge.gd -- --replay --lang=en` → REPLAY OK · 22 steps · 0 mismatches，退出码 0
