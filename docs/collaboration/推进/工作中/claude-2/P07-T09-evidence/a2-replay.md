# P07-T09 A2 回放全程

可测 `0bff31591`，按 A1 四问跟改后 `eacd4bb26` 重跑。命令：`xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_guard.gd -- --replay --lang=<zh|en>`，主窗 1600×900，中字号。每步都按真实按键操作；`ok` 行是对窗里文字与状态的核对，缩进行是右栏实际写出的内容（表格每格占一行）。中英两次都是 `REPLAY OK · 27 steps · 0 mismatches`，退出码 0。

## zh

```text
STEP 1/27 start
   ok  opens on the first sample: kite 1, round 2, round 3 on the three places; Marcus; marked as practice; goal folded; nothing confirmed
   ok  the candidates with their real block; the places are not cells; three samples
   ok  live: kite 1 main in full 9, the rounds second 5 × 40% → 2; group 9 + (5 + 5) × 40% = 13; the group wins
   ok  undo and hint off; focus on [Confirm]
   ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen
STEP 2/27 try
   ok  the goal line opens; the choice stays; nothing confirmed
STEP 3/27 confirm_full
     还没达成：三处都占着
     位置
     盾
     身份
     计入
     位 1
     鸢盾 1 · 9
     主盾，全额
     9
     位 2
     圆盾 2 · 5
     副盾
     5 × 40% → 2
     位 3
     圆盾 3 · 5
     副盾
     5 × 40% → 2
     盾组 = 9 + （5 + 5）× 40% = 13
     其他来源：没有
     最终格挡：盾组 13，主盾是鸢盾 1
     同一选择换其他角色（原规则只取最高一层）：9
     对照（原样 = 三面全装）
     盾组：13 → 13
     最终格挡：13 → 13
     主盾：鸢盾 1（不变）
     空出：没有
     挡的和原样一样
   ok  all three on: not yet, all places taken; against the start nothing changed
STEP 4/27 hint1
     提示 1/2　差在空位：三处都占着，至少要空出一处
   ok  hint 1: a free place is missing; the choice unchanged
STEP 5/27 hint2
     提示 1/2　差在空位：三处都占着，至少要空出一处
     提示 2/2　最高的一面全额计：鸢盾 1，9
     提示 2/2　其余副盾先合计再计 40%：5 + 5 = 10 → 4
   ok  hint 2: the highest in full (kite 1, 9); the others added up then 40% (5 + 5 = 10 → 4); no more hints
STEP 6/27 take_kite
   ok  the kite off: place 1 empty, round 2 the main shield, 5 + (5) × 40% = 7; result and hints gone; undo on
STEP 7/27 confirm_kite
     还没达成：盾组不到 11
     位置
     盾
     身份
     计入
     位 1
     空
     —
     —
     位 2
     圆盾 2 · 5
     主盾，全额
     5
     位 3
     圆盾 3 · 5
     副盾
     5 × 40% → 2
     盾组 = 5 + （5）× 40% = 7
     其他来源：没有
     最终格挡：盾组 7，主盾是圆盾 2
     同一选择换其他角色（原规则只取最高一层）：5
     对照（原样 = 三面全装）
     盾组：13 → 7
     最终格挡：13 → 7
     主盾：鸢盾 1 → 圆盾 2
     空出：位 1
     取下：鸢盾 1（原来是主盾，计 9）
     为此少挡 6
   ok  not yet: the group below 11; the main shield changed, the kite (main, 9) taken off, 6 given up
STEP 8/27 undo
   ok  undo: all three back, nothing confirmed
STEP 9/27 take_round2
   ok  round 2 off: place 2 empty, the group 9 + (5) × 40% = 11
STEP 10/27 confirm_round2
     达成：空出位 2，盾组 11 胜出，不少于 11。
     位置
     盾
     身份
     计入
     位 1
     鸢盾 1 · 9
     主盾，全额
     9
     位 2
     空
     —
     —
     位 3
     圆盾 3 · 5
     副盾
     5 × 40% → 2
     盾组 = 9 + （5）× 40% = 11
     其他来源：没有
     最终格挡：盾组 11，主盾是鸢盾 1
     同一选择换其他角色（原规则只取最高一层）：9
     对照（原样 = 三面全装）
     盾组：13 → 11
     最终格挡：13 → 11
     主盾：鸢盾 1（不变）
     空出：位 2
     取下：圆盾 2（原来是副盾，计 2）
     为此少挡 2
   ok  done: place 2 free, the group gives 11 and wins; main unchanged; round 2 (second, 2) taken off; 2 given up
STEP 11/27 put_back
   ok  round 2 back on the free place: as at the start
STEP 12/27 swap23
   ok  places 2 and 3 swapped: each shows its own shield (round 3 on place 2); same values
STEP 13/27 take_place2
     达成：空出位 2，盾组 11 胜出，不少于 11。
     位置
     盾
     身份
     计入
     位 1
     鸢盾 1 · 9
     主盾，全额
     9
     位 2
     空
     —
     —
     位 3
     圆盾 2 · 5
     副盾
     5 × 40% → 2
     盾组 = 9 + （5）× 40% = 11
     其他来源：没有
     最终格挡：盾组 11，主盾是鸢盾 1
     同一选择换其他角色（原规则只取最高一层）：9
     对照（原样 = 三面全装）
     盾组：13 → 11
     最终格挡：13 → 11
     主盾：鸢盾 1（不变）
     空出：位 2
     取下：圆盾 3（原来是副盾，计 2）
     挪位：圆盾 2 位 2 → 位 3
     为此少挡 2
   ok  round 3 off place 2: done too; against the start by identity: round 3 taken off, round 2 moved 2 → 3
STEP 14/27 other_ch
   ok  another character: the usual rule, 9; the seconds not counted; the Marcus line says 11; result gone
     换角色对照，不参与本题：其他角色没有协防，原规则只取最高一层，挡 9。
     位置
     盾
     身份
     计入
     位 1
     鸢盾 1 · 9
     主盾，全额
     9
     位 2
     空
     —
     —
     位 3
     圆盾 2 · 5
     原规则不计
     0
     原规则只取最高一层：盾组 = 9
     其他来源：没有
     最终格挡：盾组 9，主盾是鸢盾 1
     同一选择换回马库斯（协防）：11
     对照（原样 = 三面全装）
     盾组：13 → 9
     最终格挡：13 → 9
     主盾：鸢盾 1（不变）
     空出：位 2
     取下：圆盾 3（原来是副盾，计 2）
     挪位：圆盾 2 位 2 → 位 3
     为此少挡 4
   ok  another character is a comparison outside the goal: 9 by the usual rule, no hint to keep trying
STEP 15/27 back_marcus
   ok  Marcus again: 11
STEP 16/27 tied
   ok  the contrast sample: said it is a contrast and may have no answer; all three on; the temporary block 11 came first
STEP 17/27 tied_take
     还没达成：格挡来自其他来源
     位置
     盾
     身份
     计入
     位 1
     鸢盾 1 · 9
     主盾，全额
     9
     位 2
     空
     —
     —
     位 3
     圆盾 3 · 5
     副盾
     5 × 40% → 2
     盾组 = 9 + （5）× 40% = 11
     其他来源：临时格挡（构造，先到） 11
     最终格挡：临时格挡（构造，先到） 11（与盾组同值，按先后归先到的这一层）
     同一选择换其他角色（原规则只取最高一层）：11
     对照（原样 = 三面全装）
     盾组：13 → 11
     最终格挡：13 → 11
     主盾：鸢盾 1（不变）
     空出：位 2
     取下：圆盾 2（原来是副盾，计 2）
     为此少挡 2
   ok  a place free: the group 11 equals the temporary 11, which keeps the block; not yet: the block comes from another source
STEP 18/27 tied_hint
     提示 1/2　差在胜出来源：临时格挡（构造，先到） 11，盾组 11
     提示 1/2　差在胜出来源：临时格挡（构造，先到） 11，盾组 11
     提示 2/2　最高的一面全额计：鸢盾 1，9
     提示 2/2　另一面副盾计 40%：5 → 2
     提示 2/2　盾组与其他来源同值时（11 对 11），按先后，格挡归先到的那一层
   ok  hints: the winning source 11 against the group 11; the tie goes to the layer that was there
STEP 19/27 other10
     达成：空出位 2，盾组 11 胜出，不少于 11。
     位置
     盾
     身份
     计入
     位 1
     鸢盾 1 · 9
     主盾，全额
     9
     位 2
     空
     —
     —
     位 3
     圆盾 3 · 5
     副盾
     5 × 40% → 2
     盾组 = 9 + （5）× 40% = 11
     其他来源：临时格挡（构造，先到） 10
     最终格挡：盾组 11，主盾是鸢盾 1
     同一选择换其他角色（原规则只取最高一层）：10
     对照（原样 = 三面全装）
     盾组：13 → 11
     最终格挡：13 → 11
     主盾：鸢盾 1（不变）
     空出：位 2
     取下：圆盾 2（原来是副盾，计 2）
     为此少挡 2
   ok  the temporary block 10: the same choice holds again
STEP 20/27 three_again
   ok  back to the first sample at any time: its start, no independent source
STEP 21/27 edge
   ok  the non-shield layer: the chain mail in the studded satchel, block 2, not a shield: another source, outside the group
STEP 22/27 edge_off
   ok  the kite stops working: still on place 1 (not working); not in the group; round 2 main, 7
     还没达成：三处都占着；盾组不到 11
     位置
     盾
     身份
     计入
     位 1
     鸢盾 1 · 9
     不进组：已失效
     0
     位 2
     圆盾 2 · 5
     主盾，全额
     5
     位 3
     圆盾 3 · 5
     副盾
     5 × 40% → 2
     盾组 = 5 + （5）× 40% = 7
     其他来源：非盾物品的格挡 · 锁子甲（在铆钉挎包里） 2
     最终格挡：盾组 7，主盾是圆盾 2
     同一选择换其他角色（原规则只取最高一层）：5
     对照（原样 = 三面全装）
     盾组：13 → 7
     最终格挡：13 → 7
     主盾：鸢盾 1 → 圆盾 2
     空出：没有
     失效：鸢盾 1（仍占着位 1，原来是主盾，计 9）
     为此少挡 6
     提示 1/2　差在空位：三处都占着（失效的也占着位置），至少要空出一处
     提示 1/2　差在盾组数值：现在 7，要 11
     提示 1/2　差在空位：三处都占着（失效的也占着位置），至少要空出一处
     提示 1/2　差在盾组数值：现在 7，要 11
     提示 2/2　最高的一面全额计：圆盾 2，5
     提示 2/2　另一面副盾计 40%：5 → 2
     提示 2/2　失效的盾仍占着位置：鸢盾 1
   ok  not yet: all places taken (the one not working still takes its place), below 11; hint 2 says it
STEP 23/27 edge_restore
   ok  the kite works again: 13 as before
STEP 24/27 edge_bare
     还没达成：没有能用的盾；盾组不到 11
     位置
     盾
     身份
     计入
     位 1
     空
     —
     —
     位 2
     空
     —
     —
     位 3
     空
     —
     —
     盾组：没有能用的盾
     其他来源：非盾物品的格挡 · 锁子甲（在铆钉挎包里） 2
     最终格挡：非盾物品的格挡 · 锁子甲（在铆钉挎包里） 2
     同一选择换其他角色（原规则只取最高一层）：2
     对照（原样 = 三面全装）
     盾组：13 → 0
     最终格挡：13 → 2
     主盾：鸢盾 1 → 没有
     空出：位 1、位 2、位 3
     取下：鸢盾 1（原来是主盾，计 9）
     取下：圆盾 2（原来是副盾，计 2）
     取下：圆盾 3（原来是副盾，计 2）
     为此少挡 11
   ok  all three off: no shield; the chain mail gives 2
STEP 25/27 fold
   ok  goal folded: the comparison stays, no verdict, no hints
STEP 26/27 reset
   ok  start over: the sample's start, nothing to undo, nothing confirmed
STEP 27/27 close_window
   ok  back closes the trial and gives the opener its focus back
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 27 steps · 0 mismatches
```

## en

```text
STEP 1/27 start
   ok  opens on the first sample: kite 1, round 2, round 3 on the three places; Marcus; marked as practice; goal folded; nothing confirmed
   ok  the candidates with their real block; the places are not cells; three samples
   ok  live: kite 1 main in full 9, the rounds second 5 × 40% → 2; group 9 + (5 + 5) × 40% = 13; the group wins
   ok  undo and hint off; focus on [Confirm]
   ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen
STEP 2/27 try
   ok  the goal line opens; the choice stays; nothing confirmed
STEP 3/27 confirm_full
     Not yet: all three places are taken
     Place
     Shield
     Role
     Counts
     1
     Kite Shield 1 · 9
     Main, in full
     9
     2
     Round Shield 2 · 5
     Second
     5 × 40% → 2
     3
     Round Shield 3 · 5
     Second
     5 × 40% → 2
     Group = 9 + (5 + 5) × 40% = 13
     Other source: none
     Block in the end: the group, 13; main shield Kite Shield 1
     The same choice for another character (usual rule, highest layer only): 9
     Against the start (all three on)
     Group: 13 → 13
     Block in the end: 13 → 13
     Main shield: Kite Shield 1 (unchanged)
     Left free: none
     The same block as at the start
   ok  all three on: not yet, all places taken; against the start nothing changed
STEP 4/27 hint1
     Hint 1/2 · A free place is missing: all three are taken, at least one must be free
   ok  hint 1: a free place is missing; the choice unchanged
STEP 5/27 hint2
     Hint 1/2 · A free place is missing: all three are taken, at least one must be free
     Hint 2/2 · The highest shield counts in full: Kite Shield 1, 9
     Hint 2/2 · The other shields are added up first, then 40%: 5 + 5 = 10 → 4
   ok  hint 2: the highest in full (kite 1, 9); the others added up then 40% (5 + 5 = 10 → 4); no more hints
STEP 6/27 take_kite
   ok  the kite off: place 1 empty, round 2 the main shield, 5 + (5) × 40% = 7; result and hints gone; undo on
STEP 7/27 confirm_kite
     Not yet: the group is below 11
     Place
     Shield
     Role
     Counts
     1
     empty
     —
     —
     2
     Round Shield 2 · 5
     Main, in full
     5
     3
     Round Shield 3 · 5
     Second
     5 × 40% → 2
     Group = 5 + (5) × 40% = 7
     Other source: none
     Block in the end: the group, 7; main shield Round Shield 2
     The same choice for another character (usual rule, highest layer only): 5
     Against the start (all three on)
     Group: 13 → 7
     Block in the end: 13 → 7
     Main shield: Kite Shield 1 → Round Shield 2
     Left free: place 1
     Taken off: Kite Shield 1 (was main, counted 9)
     Block given up for it: 6
   ok  not yet: the group below 11; the main shield changed, the kite (main, 9) taken off, 6 given up
STEP 8/27 undo
   ok  undo: all three back, nothing confirmed
STEP 9/27 take_round2
   ok  round 2 off: place 2 empty, the group 9 + (5) × 40% = 11
STEP 10/27 confirm_round2
     Done: place 2 free, the group gives 11 and wins, at least 11.
     Place
     Shield
     Role
     Counts
     1
     Kite Shield 1 · 9
     Main, in full
     9
     2
     empty
     —
     —
     3
     Round Shield 3 · 5
     Second
     5 × 40% → 2
     Group = 9 + (5) × 40% = 11
     Other source: none
     Block in the end: the group, 11; main shield Kite Shield 1
     The same choice for another character (usual rule, highest layer only): 9
     Against the start (all three on)
     Group: 13 → 11
     Block in the end: 13 → 11
     Main shield: Kite Shield 1 (unchanged)
     Left free: place 2
     Taken off: Round Shield 2 (was second, counted 2)
     Block given up for it: 2
   ok  done: place 2 free, the group gives 11 and wins; main unchanged; round 2 (second, 2) taken off; 2 given up
STEP 11/27 put_back
   ok  round 2 back on the free place: as at the start
STEP 12/27 swap23
   ok  places 2 and 3 swapped: each shows its own shield (round 3 on place 2); same values
STEP 13/27 take_place2
     Done: place 2 free, the group gives 11 and wins, at least 11.
     Place
     Shield
     Role
     Counts
     1
     Kite Shield 1 · 9
     Main, in full
     9
     2
     empty
     —
     —
     3
     Round Shield 2 · 5
     Second
     5 × 40% → 2
     Group = 9 + (5) × 40% = 11
     Other source: none
     Block in the end: the group, 11; main shield Kite Shield 1
     The same choice for another character (usual rule, highest layer only): 9
     Against the start (all three on)
     Group: 13 → 11
     Block in the end: 13 → 11
     Main shield: Kite Shield 1 (unchanged)
     Left free: place 2
     Taken off: Round Shield 3 (was second, counted 2)
     Moved: Round Shield 2 place 2 → 3
     Block given up for it: 2
   ok  round 3 off place 2: done too; against the start by identity: round 3 taken off, round 2 moved 2 → 3
STEP 14/27 other_ch
   ok  another character: the usual rule, 9; the seconds not counted; the Marcus line says 11; result gone
     Another character, to compare only: no Guard, the usual rule takes the highest layer, 9.
     Place
     Shield
     Role
     Counts
     1
     Kite Shield 1 · 9
     Main, in full
     9
     2
     empty
     —
     —
     3
     Round Shield 2 · 5
     Not counted (usual rule)
     0
     Usual rule, only the highest layer: group = 9
     Other source: none
     Block in the end: the group, 9; main shield Kite Shield 1
     The same choice for Marcus (Guard): 11
     Against the start (all three on)
     Group: 13 → 9
     Block in the end: 13 → 9
     Main shield: Kite Shield 1 (unchanged)
     Left free: place 2
     Taken off: Round Shield 3 (was second, counted 2)
     Moved: Round Shield 2 place 2 → 3
     Block given up for it: 4
   ok  another character is a comparison outside the goal: 9 by the usual rule, no hint to keep trying
STEP 15/27 back_marcus
   ok  Marcus again: 11
STEP 16/27 tied
   ok  the contrast sample: said it is a contrast and may have no answer; all three on; the temporary block 11 came first
STEP 17/27 tied_take
     Not yet: the block comes from another source
     Place
     Shield
     Role
     Counts
     1
     Kite Shield 1 · 9
     Main, in full
     9
     2
     empty
     —
     —
     3
     Round Shield 3 · 5
     Second
     5 × 40% → 2
     Group = 9 + (5) × 40% = 11
     Other source: Temporary block (constructed, came first) 11
     Block in the end: Temporary block (constructed, came first) 11 (the same as the group: by order, the layer that came first)
     The same choice for another character (usual rule, highest layer only): 11
     Against the start (all three on)
     Group: 13 → 11
     Block in the end: 13 → 11
     Main shield: Kite Shield 1 (unchanged)
     Left free: place 2
     Taken off: Round Shield 2 (was second, counted 2)
     Block given up for it: 2
   ok  a place free: the group 11 equals the temporary 11, which keeps the block; not yet: the block comes from another source
STEP 18/27 tied_hint
     Hint 1/2 · The winning source: Temporary block (constructed, came first) 11, the group 11
     Hint 1/2 · The winning source: Temporary block (constructed, came first) 11, the group 11
     Hint 2/2 · The highest shield counts in full: Kite Shield 1, 9
     Hint 2/2 · The other shield counts 40%: 5 → 2
     Hint 2/2 · When the group equals another source (11 and 11), the block goes by order to the layer that came first
   ok  hints: the winning source 11 against the group 11; the tie goes to the layer that was there
STEP 19/27 other10
     Done: place 2 free, the group gives 11 and wins, at least 11.
     Place
     Shield
     Role
     Counts
     1
     Kite Shield 1 · 9
     Main, in full
     9
     2
     empty
     —
     —
     3
     Round Shield 3 · 5
     Second
     5 × 40% → 2
     Group = 9 + (5) × 40% = 11
     Other source: Temporary block (constructed, came first) 10
     Block in the end: the group, 11; main shield Kite Shield 1
     The same choice for another character (usual rule, highest layer only): 10
     Against the start (all three on)
     Group: 13 → 11
     Block in the end: 13 → 11
     Main shield: Kite Shield 1 (unchanged)
     Left free: place 2
     Taken off: Round Shield 2 (was second, counted 2)
     Block given up for it: 2
   ok  the temporary block 10: the same choice holds again
STEP 20/27 three_again
   ok  back to the first sample at any time: its start, no independent source
STEP 21/27 edge
   ok  the non-shield layer: the chain mail in the studded satchel, block 2, not a shield: another source, outside the group
STEP 22/27 edge_off
   ok  the kite stops working: still on place 1 (not working); not in the group; round 2 main, 7
     Not yet: all three places are taken; the group is below 11
     Place
     Shield
     Role
     Counts
     1
     Kite Shield 1 · 9
     Not in the group: No longer working
     0
     2
     Round Shield 2 · 5
     Main, in full
     5
     3
     Round Shield 3 · 5
     Second
     5 × 40% → 2
     Group = 5 + (5) × 40% = 7
     Other source: Block on a non-shield item · Chain Mail (in Studded Satchel) 2
     Block in the end: the group, 7; main shield Round Shield 2
     The same choice for another character (usual rule, highest layer only): 5
     Against the start (all three on)
     Group: 13 → 7
     Block in the end: 13 → 7
     Main shield: Kite Shield 1 → Round Shield 2
     Left free: none
     Stopped working: Kite Shield 1 (still on place 1; was main, counted 9)
     Block given up for it: 6
     Hint 1/2 · A free place is missing: all three are taken (one that stopped working still takes its place); at least one must be free
     Hint 1/2 · The group's value: 7 now, 11 needed
     Hint 1/2 · A free place is missing: all three are taken (one that stopped working still takes its place); at least one must be free
     Hint 1/2 · The group's value: 7 now, 11 needed
     Hint 2/2 · The highest shield counts in full: Round Shield 2, 5
     Hint 2/2 · The other shield counts 40%: 5 → 2
     Hint 2/2 · A shield that stopped working still takes its place: Kite Shield 1
   ok  not yet: all places taken (the one not working still takes its place), below 11; hint 2 says it
STEP 23/27 edge_restore
   ok  the kite works again: 13 as before
STEP 24/27 edge_bare
     Not yet: no shield that works; the group is below 11
     Place
     Shield
     Role
     Counts
     1
     empty
     —
     —
     2
     empty
     —
     —
     3
     empty
     —
     —
     Group: no shield that works
     Other source: Block on a non-shield item · Chain Mail (in Studded Satchel) 2
     Block in the end: Block on a non-shield item · Chain Mail (in Studded Satchel) 2
     The same choice for another character (usual rule, highest layer only): 2
     Against the start (all three on)
     Group: 13 → 0
     Block in the end: 13 → 2
     Main shield: Kite Shield 1 → none
     Left free: place 1, place 2, place 3
     Taken off: Kite Shield 1 (was main, counted 9)
     Taken off: Round Shield 2 (was second, counted 2)
     Taken off: Round Shield 3 (was second, counted 2)
     Block given up for it: 11
   ok  all three off: no shield; the chain mail gives 2
STEP 25/27 fold
   ok  goal folded: the comparison stays, no verdict, no hints
STEP 26/27 reset
   ok  start over: the sample's start, nothing to undo, nothing confirmed
STEP 27/27 close_window
   ok  back closes the trial and gives the opener its focus back
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 27 steps · 0 mismatches
```
