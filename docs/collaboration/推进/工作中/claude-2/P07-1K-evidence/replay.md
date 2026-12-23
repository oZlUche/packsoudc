# P07-1K 自动重放输出（中文 · 中号）

代码 `376914564`。命令：

```
PACKSDC_TEXT_SIZE=medium xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_paired_trial.gd -- --replay --shot=<目录> --lang=zh
```

退出码 0。中英 × 小中大六遍的步骤和断言输出逐行相同（只差截图路径）。截图行已去掉。

```
STEP 01 off
   ok  switch off: the pantheon page has no free trial entry
STEP 02 on
   ok  switch on: entry pressed, the single-shield trial opens
   ok  it offers "try two shields" with its note (separate, free, no rewards)
STEP 03 single_move
   ok  single: shield moved to (1,1), one undo step
STEP 04 single_card
   ok  single: pillar card switched off
STEP 05 pair_open
   ok  two-shield trial on show, the single one hidden and not modal
   ok  free trial only: no route tabs, no simulated-run keys, lent badges
   ok  asking for the simulated run does nothing
STEP 06 diagonal
   ok  A (1,1) and B (3,3) meet corner to corner: nothing moves; the gap hint says so
STEP 07 shared_edge
   ok  A to (1,2) shares an edge with B: original rule, A +1 and B +1, B outlined
STEP 08 rule_trial
   ok  same layout, trial rule: A gives 1, B gets 1 (equal), own block unchanged
   ok  nothing counted as a discovery
STEP 09 pair_undo
   ok  undo in the two-shield trial moves A back to (1,1); the single trial is as it was
STEP 10 back
   ok  back: the two-shield trial goes, the single one shows again and is modal
   ok  same board, card switches and undo record as before; focus on the key
STEP 11 single_undo
   ok  undo in the single trial: shield back to (0,1)
STEP 12 reopen
   ok  a fresh two-shield trial: A (0,0), B (0,4), original rule, no history
STEP 13 drag_esc
   ok  Esc while dragging only drops the drag: A stays at (0,0), still the two-shield trial
STEP 14 esc_back
   ok  Esc again: back to the single trial
STEP 15 drag_then_pair
   ok  key pressed mid-drag: the drag is dropped first (shield stays at (0,1)), then the two-shield trial opens
STEP 16 back_twice
   ok  back pressed twice: one return, single on show and modal, nothing else open
STEP 17 close_all
   ok  the two-shield trial's own close shuts both; the page and its entry stay
STEP 18 close
   ok  the page is still there; nothing left open
   ok  save state untouched (meta)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (48 before, nothing written or added)
REPLAY OK · 18 steps · 0 mismatches
```
