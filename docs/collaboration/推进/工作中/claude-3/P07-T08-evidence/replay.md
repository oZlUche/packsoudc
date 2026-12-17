# P07-T08 重放记录（headless，Godot 4.7.1）

命令：`godot --headless --path . --script res://tools/p07/p07_trial_scout.gd -- --replay --lang=zh|en`，退出码 0。

## zh

```
STEP 01 open
   ok  window open: two ways, at S, goal folded, nothing judged, Ambush grey
STEP 02 goal
   ok  Try it: the goal line shows, nothing else changes
STEP 03 direct
   ok  S → A → E, ambush: extra 0, 130 left, foe 1.6 s before you: not yet (earlier)
STEP 04 quote
   ok  Peek 2 at A: the cost shows (insight 3, foe 2.4 s, 1 over), nothing paid yet
STEP 05 same_second
   ok  pay 2, straight in: extra 2, foe 2.4 s = you 2.4 s → same second, not first
STEP 06 undo_pay
   ok  undo twice: back at A, the Peek payment taken back, Peek open again, no result
STEP 07 peek3
   ok  A, Peek 3, straight in: extra 3, 130 left, foe 2.8 s after you: met
STEP 08 detour2
   ok  retry, A → C → B, Peek 2, E: extra 4, 120 left, foe 2.8 s: met (a second solution)
STEP 09 detour3_hints
   ok  same detour, Peek 3: extra 5 > 4: over the budget, two hint levels, no place or payment picked
STEP 10 peek_then_detour
   ok  Peek 3 at A, then round to B: a second Peek is refused, the quote stays empty
STEP 11 illegal
   ok  S → E and A → B are not links: refused with the reason, nothing moves
STEP 12 revisit
   ok  A → C → A → C → B: steps 5, Marks only A and B (passing again gives none)
STEP 13 no_way
   ok  no way in: E can't be reached, no comparable route, no result
STEP 14 bad_entry
   ok  only way in is a search spot: no Mark, 140 left, same second: not met (Health and same second)
STEP 15 leave
   ok  Back before reaching the foe: the window goes, focus back on the opener, nothing judged
STEP 16 reenter
   ok  open again: a fresh start (two ways, at S, goal folded, nothing paid)
STEP 17 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 17 steps · 0 mismatches
```

## en

```
STEP 01 open
   ok  window open: two ways, at S, goal folded, nothing judged, Ambush grey
STEP 02 goal
   ok  Try it: the goal line shows, nothing else changes
STEP 03 direct
   ok  S → A → E, ambush: extra 0, 130 left, foe 1.6 s before you: not yet (earlier)
STEP 04 quote
   ok  Peek 2 at A: the cost shows (insight 3, foe 2.4 s, 1 over), nothing paid yet
STEP 05 same_second
   ok  pay 2, straight in: extra 2, foe 2.4 s = you 2.4 s → same second, not first
STEP 06 undo_pay
   ok  undo twice: back at A, the Peek payment taken back, Peek open again, no result
STEP 07 peek3
   ok  A, Peek 3, straight in: extra 3, 130 left, foe 2.8 s after you: met
STEP 08 detour2
   ok  retry, A → C → B, Peek 2, E: extra 4, 120 left, foe 2.8 s: met (a second solution)
STEP 09 detour3_hints
   ok  same detour, Peek 3: extra 5 > 4: over the budget, two hint levels, no place or payment picked
STEP 10 peek_then_detour
   ok  Peek 3 at A, then round to B: a second Peek is refused, the quote stays empty
STEP 11 illegal
   ok  S → E and A → B are not links: refused with the reason, nothing moves
STEP 12 revisit
   ok  A → C → A → C → B: steps 5, Marks only A and B (passing again gives none)
STEP 13 no_way
   ok  no way in: E can't be reached, no comparable route, no result
STEP 14 bad_entry
   ok  only way in is a search spot: no Mark, 140 left, same second: not met (Health and same second)
STEP 15 leave
   ok  Back before reaching the foe: the window goes, focus back on the opener, nothing judged
STEP 16 reenter
   ok  open again: a fresh start (two ways, at S, goal folded, nothing paid)
STEP 17 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 17 steps · 0 mismatches
```
