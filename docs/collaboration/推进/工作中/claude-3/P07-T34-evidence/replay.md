# P07-T34 `--replay` 输出（中、英）

## zh

```

STEP 01 open
   ok  window open: at 0, two changes, no waymark, five targets, the map shows, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 preview
   ok  6 picked: two edges, chances only, nothing spent
STEP 04 far_need
   ok  9 without Far Reach: cannot confirm (exactly three edges)
STEP 05 six
   ok  6 changed from two edges: one waymark, one change left
STEP 06 six_nine
   ok  six_nine: 6 in two steps, two different waymarks, time 0: met; original time 2
STEP 07 nine_six
   ok  nine_six: 6 in two steps, two different waymarks, time 0: met; original time 2
STEP 08 six_only
   ok  one waymark only: time 1, not met (marks, time)
STEP 09 one_only
   ok  1 is one edge: no waymark at all
STEP 10 six_back
   ok  away and back: the step back uses the waymark, still at 0
STEP 11 hints
   ok  hint 1: where / steps / time / waymarks; hint 2: distances step by step
STEP 12 no_road
   ok  no road from 0 to 6: refused, nothing moved
STEP 13 regret_shown
   ok  with Take Back: a single result waits, take or keep
STEP 14 regret_keep
   ok  kept the old type: no waymark, the use counts
STEP 15 regret_route
   ok  Take Back sample, both taken: the same walk, compared only
STEP 16 resend
   ok  the same confirm again: nothing recorded
STEP 17 save
   ok  read back after a step: at 3, the waymark used stays used
STEP 18 chapter
   ok  next chapter: the unused waymark lapses
STEP 19 stale
   ok  an older copy's callback: refused, the new copy unchanged
STEP 20 undo
   ok  step back: at 3 again, one waymark left
STEP 21 focus
   ok  keyboard: target, Far Reach, confirm → a step, step → step to 6, sample chip
STEP 22 leave
   ok  Back: the window goes, focus back on the opener
STEP 23 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 24 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 24 steps · 0 mismatches
```

## en

```

STEP 01 open
   ok  window open: at 0, two changes, no waymark, five targets, the map shows, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 preview
   ok  6 picked: two edges, chances only, nothing spent
STEP 04 far_need
   ok  9 without Far Reach: cannot confirm (exactly three edges)
STEP 05 six
   ok  6 changed from two edges: one waymark, one change left
STEP 06 six_nine
   ok  six_nine: 6 in two steps, two different waymarks, time 0: met; original time 2
STEP 07 nine_six
   ok  nine_six: 6 in two steps, two different waymarks, time 0: met; original time 2
STEP 08 six_only
   ok  one waymark only: time 1, not met (marks, time)
STEP 09 one_only
   ok  1 is one edge: no waymark at all
STEP 10 six_back
   ok  away and back: the step back uses the waymark, still at 0
STEP 11 hints
   ok  hint 1: where / steps / time / waymarks; hint 2: distances step by step
STEP 12 no_road
   ok  no road from 0 to 6: refused, nothing moved
STEP 13 regret_shown
   ok  with Take Back: a single result waits, take or keep
STEP 14 regret_keep
   ok  kept the old type: no waymark, the use counts
STEP 15 regret_route
   ok  Take Back sample, both taken: the same walk, compared only
STEP 16 resend
   ok  the same confirm again: nothing recorded
STEP 17 save
   ok  read back after a step: at 3, the waymark used stays used
STEP 18 chapter
   ok  next chapter: the unused waymark lapses
STEP 19 stale
   ok  an older copy's callback: refused, the new copy unchanged
STEP 20 undo
   ok  step back: at 3 again, one waymark left
STEP 21 focus
   ok  keyboard: target, Far Reach, confirm → a step, step → step to 6, sample chip
STEP 22 leave
   ok  Back: the window goes, focus back on the opener
STEP 23 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 24 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 24 steps · 0 mismatches
```
