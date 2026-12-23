# P07-1O 自动重放（中文中号，无头）

代码 `690fecb9e`。命令：`godot --headless --path . --script res://tools/p07/earth_challenge.gd -- --replay --lang=zh`，退出码 0。中英 × 小中大六遍截图版和中英两遍无头版的步骤、断言、解法行逐字相同（md5 45ec23d0b1a9）。

```
STEP 01 skip
   ok  real entry: pantheon page → single trial → "try two shields"; goal key there, goal closed, nothing asked
STEP 02 goal_open
   ok  goal opened on the layout on show (start: A (0,0), B (0,4), nothing reset), A and B named, A picked for hints
   ok  not yet: A is on the edge (ground), the gap first, examples only on request
STEP 03 diagonal
   ok  A (1,1), B (3,3) corner to corner: not yet (no neighbour); "what's missing" says corner only
STEP 04 edge_shared
   ok  A (0,0) shares an edge with B (2,0) but sits on the edge: not yet (ground), nothing passed on
STEP 05 rule_off
   ok  A (1,2) pillar next to B (3,3): this layout would share, but the original rule is on: not met, says turn the trial on
   SOLUTION solution 1: A (1, 2) · B (3, 3) · layers A pillar, B dome · 1A original { 1500000100: 1, 1500000101: 1 } → trial { 1500000100: 0, 1500000101: 2 } · A extra 1 → 0, B extra 1 → 2, B own block 7 → 7, B total 8 → 9 · A gives 1, B gains 1
STEP 06 trial_on
   ok  trial on: met; A gives 1 (extra +1 → +0), B gains 1 (extra +1 → +2), B's own block unchanged, answered in place
   ok  nothing counted as a discovery
STEP 07 undo
   ok  undo: A back to (0,0), not met any more
STEP 08 redo
   ok  A to (1,2) again: met again
STEP 09 fold_goal
   ok  fold: the plain trial goes on (layout, rule, numbers the same), A no longer picked, no goal text
STEP 10 reopen_goal
   ok  open again on a layout that already meets it: the answer straight away
STEP 11 again
   ok  "try another layout": back to the start layout, the goal and the trial rule stay, not met
   SOLUTION solution 2: A (1, 1) · B (3, 1) · layers A pillar, B pillar · 1A original { 1500000100: 1, 1500000101: 1 } → trial { 1500000100: 0, 1500000101: 2 } · A extra 1 → 0, B extra 1 → 2, B own block 7 → 7, B total 8 → 9 · A gives 1, B gains 1
STEP 12 solution_2
   ok  second layout: A (1,1), B (3,1) both pillars, met: A gives 1, B gains 1
STEP 13 counter
   ok  same layout, trial rule off: not met (counter example)
STEP 14 drag_cancel
   ok  holding B over another spot: the goal still reads the layout put down, and says it judges after the drop
STEP 15 reset
   ok  Esc drops the drag (B where it was); then trial on and reset: start layout, goal still open, not met
STEP 16 hint_gap
   ok  "what's missing" on A: the edge gap
STEP 17 hint_example
   ok  "show a layout" on request: an outlined one-move example for A, nothing moved
STEP 18 hint_fold
   ok  hints hidden: no example, no source; the goal stays
STEP 19 fold_goal_2
   ok  goal folded again: plain trial
STEP 20 back
   ok  back: the two-shield trial goes, the single one as it was (board, card switches, undo record), focus on its key
STEP 21 reenter
   ok  enter again: a fresh trial, goal closed (not kept across windows), start layout, original rule
STEP 22 close
   ok  back again: single trial on show, nothing else open
   ok  save state untouched (meta)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (48 before, nothing written or added)
REPLAY OK · 22 steps · 0 mismatches
```

截图：中文中号、英文大号各 13 张，其余四档各 5 张（打开题目、做到、反例、看一种摆法、再进），宽 960。
