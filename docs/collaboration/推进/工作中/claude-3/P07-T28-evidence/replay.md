# P07-T28 `--replay` 输出（中、英）

## zh

```

STEP 01 open
   ok  window open: on E after the slip, 1 left, countdown 3, 0 steps; recovery page with the next hand 70 %; goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 direct
   ok  straight to B: 1 step, 2 left, not met again
STEP 04 detour
   ok  A, E, free escape, B: met again but 3 steps, 0 left
STEP 05 again
   ok  again on E, free escape, B: 1 step, 2 left, same enemy, item kept, 1 left: met
STEP 06 hints
   ok  hint 1: not met again; hint 2: a new encounter is not a new enemy
STEP 07 early_walk
   ok  walking before escaping: refused, still on E
STEP 08 away_again
   ok  challenge again away from E: refused
STEP 09 a_to_b
   ok  A straight to B: refused
STEP 10 countdown
   ok  countdown 0: no more walking
STEP 11 resend
   ok  the same confirm again: the first result, nothing paid again
STEP 12 stale
   ok  a confirm from an older page: not sent
STEP 13 swap
   ok  another enemy on E: not the original
STEP 14 save
   ok  saved and read back mid-way: still met, nothing walked by itself
STEP 15 zero
   ok  no Wits left, nothing stolen this time: the free escape still works (compared only)
STEP 16 drop
   ok  the first item dropped: compared only, the item gone
STEP 17 plain
   ok  Marcus caught: no walking after the failed escape
STEP 18 undo
   ok  step back: on E after the free escape, replayed from the saved state
STEP 19 focus
   ok  keyboard: Challenge again stays, the page's choice moves on to the map, B stays, the sample chip stays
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
   ok  window open: on E after the slip, 1 left, countdown 3, 0 steps; recovery page with the next hand 70 %; goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 direct
   ok  straight to B: 1 step, 2 left, not met again
STEP 04 detour
   ok  A, E, free escape, B: met again but 3 steps, 0 left
STEP 05 again
   ok  again on E, free escape, B: 1 step, 2 left, same enemy, item kept, 1 left: met
STEP 06 hints
   ok  hint 1: not met again; hint 2: a new encounter is not a new enemy
STEP 07 early_walk
   ok  walking before escaping: refused, still on E
STEP 08 away_again
   ok  challenge again away from E: refused
STEP 09 a_to_b
   ok  A straight to B: refused
STEP 10 countdown
   ok  countdown 0: no more walking
STEP 11 resend
   ok  the same confirm again: the first result, nothing paid again
STEP 12 stale
   ok  a confirm from an older page: not sent
STEP 13 swap
   ok  another enemy on E: not the original
STEP 14 save
   ok  saved and read back mid-way: still met, nothing walked by itself
STEP 15 zero
   ok  no Wits left, nothing stolen this time: the free escape still works (compared only)
STEP 16 drop
   ok  the first item dropped: compared only, the item gone
STEP 17 plain
   ok  Marcus caught: no walking after the failed escape
STEP 18 undo
   ok  step back: on E after the free escape, replayed from the saved state
STEP 19 focus
   ok  keyboard: Challenge again stays, the page's choice moves on to the map, B stays, the sample chip stays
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
