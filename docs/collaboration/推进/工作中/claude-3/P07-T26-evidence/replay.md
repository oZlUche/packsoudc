# P07-T26 `--replay` 输出（中、英）

## zh

```

STEP 01 open
   ok  window open: the main run, nothing picked, Next off, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 plain
   ok  plain, guessed me first, four steps: 140 left, foe 1.2 s first, +4 then +0; not met, the guess wrong
STEP 04 rush
   ok  re-pick rush: 160 left, me 0.9 s first, +8 then +0; met, the guess right; side by side 20 / 1.5 / 4
STEP 05 stepwise
   ok  two steps: the ambush and +8 so far, not all shown
STEP 06 hints
   ok  hint 1: foe 1.2 s, you 2.4 s; hint 2: rush 1.5 s earlier, 2.4 → 0.9
STEP 07 miss
   ok  rush, first hit misses: the foe acts, the 3.0 s hit only +4; compared only
STEP 08 dodged
   ok  the foe's blow dodged: still its act, +4
STEP 09 dot
   ok  only damage over time: the foe has not acted, +8
STEP 10 extra
   ok  extra and counter take no Wait: plain still +4
STEP 11 early
   ok  start 1.0 s: rush at 0.0 at the earliest, +8; plain at 1.0 also before the foe
STEP 12 tie_foe
   ok  12 against 12, the foe's input first: +4
STEP 13 tie_me
   ok  12 against 12, my input first: +8
STEP 14 resend
   ok  send again twice: +8 counted once (8 in all)
STEP 15 undo
   ok  step back twice: two shown, Wait used once by the first hit
STEP 16 focus
   ok  keyboard: the pick, the guess, Next, then Send again after Reveal all
STEP 17 leave
   ok  Back: the window goes, focus back on the opener
STEP 18 reopen
   ok  open again: a fresh start (goal folded, nothing picked)
STEP 19 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 19 steps · 0 mismatches
```

## en

```

STEP 01 open
   ok  window open: the main run, nothing picked, Next off, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 plain
   ok  plain, guessed me first, four steps: 140 left, foe 1.2 s first, +4 then +0; not met, the guess wrong
STEP 04 rush
   ok  re-pick rush: 160 left, me 0.9 s first, +8 then +0; met, the guess right; side by side 20 / 1.5 / 4
STEP 05 stepwise
   ok  two steps: the ambush and +8 so far, not all shown
STEP 06 hints
   ok  hint 1: foe 1.2 s, you 2.4 s; hint 2: rush 1.5 s earlier, 2.4 → 0.9
STEP 07 miss
   ok  rush, first hit misses: the foe acts, the 3.0 s hit only +4; compared only
STEP 08 dodged
   ok  the foe's blow dodged: still its act, +4
STEP 09 dot
   ok  only damage over time: the foe has not acted, +8
STEP 10 extra
   ok  extra and counter take no Wait: plain still +4
STEP 11 early
   ok  start 1.0 s: rush at 0.0 at the earliest, +8; plain at 1.0 also before the foe
STEP 12 tie_foe
   ok  12 against 12, the foe's input first: +4
STEP 13 tie_me
   ok  12 against 12, my input first: +8
STEP 14 resend
   ok  send again twice: +8 counted once (8 in all)
STEP 15 undo
   ok  step back twice: two shown, Wait used once by the first hit
STEP 16 focus
   ok  keyboard: the pick, the guess, Next, then Send again after Reveal all
STEP 17 leave
   ok  Back: the window goes, focus back on the opener
STEP 18 reopen
   ok  open again: a fresh start (goal folded, nothing picked)
STEP 19 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 19 steps · 0 mismatches
```
