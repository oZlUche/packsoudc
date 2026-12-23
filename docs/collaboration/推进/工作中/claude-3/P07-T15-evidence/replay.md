# P07-T15 --replay --lang=zh（退出码 0）

```
STEP 01 open
   ok  window open: at the start, 31 of 64, 03P1 + 03P2, goal folded, original 4 time / 16 shield
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 at_c
   ok  A, B, C walked: three counted, one stored, 3 time; quote of D shows the cut
STEP 04 take_c
   ok  take at C: 52, not light, the quote of D keeps the store (1 time)
STEP 05 orig_fight
   ok  the original: leaves C at 52, 4 time, 16 shield, store still there: over time
STEP 06 d_way
   ok  take at D: a preview before the fight, then 3 time, 16 shield: met
STEP 07 nothing
   ok  take nothing: 3 time, no shield; two hints
STEP 08 one_only
   ok  a second good refused (at most one), nothing changes
STEP 09 d20
   ok  D goods 20: 51 of 64, 8 shield: not met
STEP 10 d22
   ok  D goods 22: 53, 16 shield: met
STEP 11 short
   ok  B a shop: two counted, nothing stored, 4 time
STEP 12 half
   ok  32 on the body: half load, nothing counts, 4 time
STEP 13 back
   ok  A, B, back to A and B, then C: the returns do not count
STEP 14 portal
   ok  portal to B: not walked, no store, 4 time
STEP 15 free
   ok  C→D free: the store stays, 3 time
STEP 16 dash
   ok  dash on the long road: 3 gold, 2 → 1, the store stays
STEP 17 dash_cut
   ok  undo, the normal cut: 2 → 1, the store spent, gold kept
STEP 18 dash1
   ok  dash on a road of 1: refused (no gain), nothing taken, still at C
STEP 19 poor
   ok  dash with 2 gold: refused, nothing taken
STEP 20 cancel
   ok  arm then cancel: the step is a normal cut, no gold taken
STEP 21 undo_pick
   ok  undo the pickup: the good back on C's ground, 31, the store kept
STEP 22 focus
   ok  keyboard: focus follows the walked node, stays on C after the pickup, on the fight key after it
STEP 23 leave
   ok  Back: the window goes, focus back on the opener
STEP 24 reenter
   ok  open again: a fresh start (the start, goal folded)
STEP 25 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 25 steps · 0 mismatches
```
