# P07-T29 `--replay` 输出（中、英）

## zh

```

STEP 01 open
   ok  window open: chapter 1, 3 left, 08P4, original 10 %, not looked, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 nothing
   ok  nothing prechecked, looked: 10 %, not met (short 3)
STEP 04 a0_b0_b1
   ok  A 0, B 0, B 1: B counts once, 8 %, 0 left, not met
STEP 05 a0_a0_b1
   ok  A 0, A 0 again, B 1: 8 %, one left; the look again is free
STEP 06 a0_b1_k1
   ok  A 0, B 1, kite 1: 7 %, down 3 points (30 %), met
STEP 07 order
   ok  order swapped, search 2 and 3: the fall stays 3 points, met
STEP 08 hints
   ok  hint 1: one point short, one check left; hint 2: counted by piece
STEP 09 kite0
   ok  kite slot 0: refused, nothing spent
STEP 10 cancel
   ok  before confirm: the cost only; cancel spends nothing
STEP 11 no_left
   ok  no checks left: A 0 again still works, nothing more counted
STEP 12 chapter
   ok  next chapter: 3 left, cut back to 0, 10 %; A 0 is a look again
STEP 13 resend
   ok  the same confirm again: the first result, nothing spent again
STEP 14 old
   ok  a confirm from chapter 1 sent in chapter 2: refused
STEP 15 both
   ok  08P2 + 08P4: B with both slots counts one piece (compared only)
STEP 16 none
   ok  no 08P4: three pieces lower nothing (compared only)
STEP 17 carry
   ok  B 0 seen in chapter 1 of a copy: B 1 in chapter 2 counts
STEP 18 undo
   ok  step back: A 0 and B 1 left, 8 %
STEP 19 focus
   ok  keyboard: piece chip, slot chip, confirm moves to the look key, k chip, sample chip keep the focus
STEP 20 leave
   ok  Back: the window goes, focus back on the opener
STEP 21 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 22 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 22 steps · 0 mismatches
```

## en

```

STEP 01 open
   ok  window open: chapter 1, 3 left, 08P4, original 10 %, not looked, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 nothing
   ok  nothing prechecked, looked: 10 %, not met (short 3)
STEP 04 a0_b0_b1
   ok  A 0, B 0, B 1: B counts once, 8 %, 0 left, not met
STEP 05 a0_a0_b1
   ok  A 0, A 0 again, B 1: 8 %, one left; the look again is free
STEP 06 a0_b1_k1
   ok  A 0, B 1, kite 1: 7 %, down 3 points (30 %), met
STEP 07 order
   ok  order swapped, search 2 and 3: the fall stays 3 points, met
STEP 08 hints
   ok  hint 1: one point short, one check left; hint 2: counted by piece
STEP 09 kite0
   ok  kite slot 0: refused, nothing spent
STEP 10 cancel
   ok  before confirm: the cost only; cancel spends nothing
STEP 11 no_left
   ok  no checks left: A 0 again still works, nothing more counted
STEP 12 chapter
   ok  next chapter: 3 left, cut back to 0, 10 %; A 0 is a look again
STEP 13 resend
   ok  the same confirm again: the first result, nothing spent again
STEP 14 old
   ok  a confirm from chapter 1 sent in chapter 2: refused
STEP 15 both
   ok  08P2 + 08P4: B with both slots counts one piece (compared only)
STEP 16 none
   ok  no 08P4: three pieces lower nothing (compared only)
STEP 17 carry
   ok  B 0 seen in chapter 1 of a copy: B 1 in chapter 2 counts
STEP 18 undo
   ok  step back: A 0 and B 1 left, 8 %
STEP 19 focus
   ok  keyboard: piece chip, slot chip, confirm moves to the look key, k chip, sample chip keep the focus
STEP 20 leave
   ok  Back: the window goes, focus back on the opener
STEP 21 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 22 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 22 steps · 0 mismatches
```
