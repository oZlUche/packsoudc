# P07-1C 自动重放输出

`tools/p07/earth_demo.gd --replay`，Godot 4.7.1，代码 `a7ba4500b`。前 6 组用 `xvfb-run -a godot --path . --rendering-driver opengl3` 加 `--shot` 截图，最后一组无头不截图。每组退出码 0。

## zh small
```
STEP 01 start
   ok  A ground +2, B +0, nobody gets it
STEP 02 hover
   ok  hover marks B, A still at (0,0)
STEP 03 drop
   ok  original rule: A +1, B +1
STEP 04 trial_on
   ok  trial: A +0, B +2
STEP 05 away
   ok  B moved off: no neighbour, nobody gets it
STEP 06 undo
   ok  undo puts B back: B +2 again
STEP 07 reset
   ok  reset: back to start, A ground
STEP 08 practice
   ok  practice board at start, not discovered
STEP 09 settle_alone
   ok  ground only gives itself: self_only, not discovered
STEP 10 arrange
   ok  practice A at (1,2) beside B
STEP 11 settle_normal
   ok  normal transfer: offerable, still not discovered
STEP 12 pick
   ok  next pick offers the trial
STEP 13 accept
   ok  trial accepted this run
STEP 14 settle_trial
   ok  trial transfer: discovered
STEP 15 defeat
   ok  defeat keeps discovery, run 2, preference off
STEP 16 prefer_on
   ok  preference on for next run
STEP 17 defeat_again
   ok  run 3 starts with the extra option
STEP 18 pick_again
   ok  no first-discovery offer after discovery
STEP 19 close
   ok  closed: practice save destroyed
   ok  uid counter untouched
   ok  global random stream untouched
REPLAY OK · 19 steps · 0 mismatches
```

## en small
```
STEP 01 start
   ok  A ground +2, B +0, nobody gets it
STEP 02 hover
   ok  hover marks B, A still at (0,0)
STEP 03 drop
   ok  original rule: A +1, B +1
STEP 04 trial_on
   ok  trial: A +0, B +2
STEP 05 away
   ok  B moved off: no neighbour, nobody gets it
STEP 06 undo
   ok  undo puts B back: B +2 again
STEP 07 reset
   ok  reset: back to start, A ground
STEP 08 practice
   ok  practice board at start, not discovered
STEP 09 settle_alone
   ok  ground only gives itself: self_only, not discovered
STEP 10 arrange
   ok  practice A at (1,2) beside B
STEP 11 settle_normal
   ok  normal transfer: offerable, still not discovered
STEP 12 pick
   ok  next pick offers the trial
STEP 13 accept
   ok  trial accepted this run
STEP 14 settle_trial
   ok  trial transfer: discovered
STEP 15 defeat
   ok  defeat keeps discovery, run 2, preference off
STEP 16 prefer_on
   ok  preference on for next run
STEP 17 defeat_again
   ok  run 3 starts with the extra option
STEP 18 pick_again
   ok  no first-discovery offer after discovery
STEP 19 close
   ok  closed: practice save destroyed
   ok  uid counter untouched
   ok  global random stream untouched
REPLAY OK · 19 steps · 0 mismatches
```

## zh medium
```
STEP 01 start
   ok  A ground +2, B +0, nobody gets it
STEP 02 hover
   ok  hover marks B, A still at (0,0)
STEP 03 drop
   ok  original rule: A +1, B +1
STEP 04 trial_on
   ok  trial: A +0, B +2
STEP 05 away
   ok  B moved off: no neighbour, nobody gets it
STEP 06 undo
   ok  undo puts B back: B +2 again
STEP 07 reset
   ok  reset: back to start, A ground
STEP 08 practice
   ok  practice board at start, not discovered
STEP 09 settle_alone
   ok  ground only gives itself: self_only, not discovered
STEP 10 arrange
   ok  practice A at (1,2) beside B
STEP 11 settle_normal
   ok  normal transfer: offerable, still not discovered
STEP 12 pick
   ok  next pick offers the trial
STEP 13 accept
   ok  trial accepted this run
STEP 14 settle_trial
   ok  trial transfer: discovered
STEP 15 defeat
   ok  defeat keeps discovery, run 2, preference off
STEP 16 prefer_on
   ok  preference on for next run
STEP 17 defeat_again
   ok  run 3 starts with the extra option
STEP 18 pick_again
   ok  no first-discovery offer after discovery
STEP 19 close
   ok  closed: practice save destroyed
   ok  uid counter untouched
   ok  global random stream untouched
REPLAY OK · 19 steps · 0 mismatches
```

## en medium
```
STEP 01 start
   ok  A ground +2, B +0, nobody gets it
STEP 02 hover
   ok  hover marks B, A still at (0,0)
STEP 03 drop
   ok  original rule: A +1, B +1
STEP 04 trial_on
   ok  trial: A +0, B +2
STEP 05 away
   ok  B moved off: no neighbour, nobody gets it
STEP 06 undo
   ok  undo puts B back: B +2 again
STEP 07 reset
   ok  reset: back to start, A ground
STEP 08 practice
   ok  practice board at start, not discovered
STEP 09 settle_alone
   ok  ground only gives itself: self_only, not discovered
STEP 10 arrange
   ok  practice A at (1,2) beside B
STEP 11 settle_normal
   ok  normal transfer: offerable, still not discovered
STEP 12 pick
   ok  next pick offers the trial
STEP 13 accept
   ok  trial accepted this run
STEP 14 settle_trial
   ok  trial transfer: discovered
STEP 15 defeat
   ok  defeat keeps discovery, run 2, preference off
STEP 16 prefer_on
   ok  preference on for next run
STEP 17 defeat_again
   ok  run 3 starts with the extra option
STEP 18 pick_again
   ok  no first-discovery offer after discovery
STEP 19 close
   ok  closed: practice save destroyed
   ok  uid counter untouched
   ok  global random stream untouched
REPLAY OK · 19 steps · 0 mismatches
```

## zh large
```
STEP 01 start
   ok  A ground +2, B +0, nobody gets it
STEP 02 hover
   ok  hover marks B, A still at (0,0)
STEP 03 drop
   ok  original rule: A +1, B +1
STEP 04 trial_on
   ok  trial: A +0, B +2
STEP 05 away
   ok  B moved off: no neighbour, nobody gets it
STEP 06 undo
   ok  undo puts B back: B +2 again
STEP 07 reset
   ok  reset: back to start, A ground
STEP 08 practice
   ok  practice board at start, not discovered
STEP 09 settle_alone
   ok  ground only gives itself: self_only, not discovered
STEP 10 arrange
   ok  practice A at (1,2) beside B
STEP 11 settle_normal
   ok  normal transfer: offerable, still not discovered
STEP 12 pick
   ok  next pick offers the trial
STEP 13 accept
   ok  trial accepted this run
STEP 14 settle_trial
   ok  trial transfer: discovered
STEP 15 defeat
   ok  defeat keeps discovery, run 2, preference off
STEP 16 prefer_on
   ok  preference on for next run
STEP 17 defeat_again
   ok  run 3 starts with the extra option
STEP 18 pick_again
   ok  no first-discovery offer after discovery
STEP 19 close
   ok  closed: practice save destroyed
   ok  uid counter untouched
   ok  global random stream untouched
REPLAY OK · 19 steps · 0 mismatches
```

## en large
```
STEP 01 start
   ok  A ground +2, B +0, nobody gets it
STEP 02 hover
   ok  hover marks B, A still at (0,0)
STEP 03 drop
   ok  original rule: A +1, B +1
STEP 04 trial_on
   ok  trial: A +0, B +2
STEP 05 away
   ok  B moved off: no neighbour, nobody gets it
STEP 06 undo
   ok  undo puts B back: B +2 again
STEP 07 reset
   ok  reset: back to start, A ground
STEP 08 practice
   ok  practice board at start, not discovered
STEP 09 settle_alone
   ok  ground only gives itself: self_only, not discovered
STEP 10 arrange
   ok  practice A at (1,2) beside B
STEP 11 settle_normal
   ok  normal transfer: offerable, still not discovered
STEP 12 pick
   ok  next pick offers the trial
STEP 13 accept
   ok  trial accepted this run
STEP 14 settle_trial
   ok  trial transfer: discovered
STEP 15 defeat
   ok  defeat keeps discovery, run 2, preference off
STEP 16 prefer_on
   ok  preference on for next run
STEP 17 defeat_again
   ok  run 3 starts with the extra option
STEP 18 pick_again
   ok  no first-discovery offer after discovery
STEP 19 close
   ok  closed: practice save destroyed
   ok  uid counter untouched
   ok  global random stream untouched
REPLAY OK · 19 steps · 0 mismatches
```

## 无头 zh medium
```
STEP 01 start
   ok  A ground +2, B +0, nobody gets it
STEP 02 hover
   ok  hover marks B, A still at (0,0)
STEP 03 drop
   ok  original rule: A +1, B +1
STEP 04 trial_on
   ok  trial: A +0, B +2
STEP 05 away
   ok  B moved off: no neighbour, nobody gets it
STEP 06 undo
   ok  undo puts B back: B +2 again
STEP 07 reset
   ok  reset: back to start, A ground
STEP 08 practice
   ok  practice board at start, not discovered
STEP 09 settle_alone
   ok  ground only gives itself: self_only, not discovered
STEP 10 arrange
   ok  practice A at (1,2) beside B
STEP 11 settle_normal
   ok  normal transfer: offerable, still not discovered
STEP 12 pick
   ok  next pick offers the trial
STEP 13 accept
   ok  trial accepted this run
STEP 14 settle_trial
   ok  trial transfer: discovered
STEP 15 defeat
   ok  defeat keeps discovery, run 2, preference off
STEP 16 prefer_on
   ok  preference on for next run
STEP 17 defeat_again
   ok  run 3 starts with the extra option
STEP 18 pick_again
   ok  no first-discovery offer after discovery
STEP 19 close
   ok  closed: practice save destroyed
   ok  uid counter untouched
   ok  global random stream untouched
REPLAY OK · 19 steps · 0 mismatches
```
