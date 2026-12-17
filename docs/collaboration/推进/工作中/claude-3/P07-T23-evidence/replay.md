# P07-T23 --replay --lang=zh

```

STEP 01 open
   ok  window open: the main run, nothing picked, Next off, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 pick1
   ok  insight 1, guessed +6, three steps: +3, blocks 6, loses 2, no more; not met, the guess wrong
STEP 04 pick2
   ok  re-pick insight 2: the same events, +3 and +6, blocks 8, no loss; met, the guess +6 right
STEP 05 guess_wrong
   ok  a wrong guess (+3): still met
STEP 06 stepwise
   ok  one step: +3 so far, not all shown
STEP 07 hints
   ok  hint 1 names #2 and 2 lost; hint 2: 4 + 2 × 1 = 6 against 8
STEP 08 self_loss
   ok  self loss after the first hit: no +6 even with the blow held; compared only
STEP 09 prefix
   ok  a lost point first: neither hit adds
STEP 10 zero
   ok  a blow fully held (0): Seeing Through unused, +6
STEP 11 counter
   ok  a counter does not count; the next own hit +6
STEP 12 miss
   ok  an own miss does not count; the next own hit +6
STEP 13 multi
   ok  three segments count once
STEP 14 tail
   ok  one more blow of 1: Seeing Through spent, 1 lost
STEP 15 resend
   ok  send again twice: the gain shows once (+3, +6, 9 in all)
STEP 16 undo
   ok  step back three times: two shown, replayed from the start, Seeing Through still used once
STEP 17 focus
   ok  keyboard: the pick, the guess, Next, then Send again after Reveal all
STEP 18 leave
   ok  Back: the window goes, focus back on the opener
STEP 19 reopen
   ok  open again: a fresh start (goal folded, nothing picked)
STEP 20 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 20 steps · 0 mismatches
exit 0
```

# P07-T23 --replay --lang=en

```

STEP 01 open
   ok  window open: the main run, nothing picked, Next off, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 pick1
   ok  insight 1, guessed +6, three steps: +3, blocks 6, loses 2, no more; not met, the guess wrong
STEP 04 pick2
   ok  re-pick insight 2: the same events, +3 and +6, blocks 8, no loss; met, the guess +6 right
STEP 05 guess_wrong
   ok  a wrong guess (+3): still met
STEP 06 stepwise
   ok  one step: +3 so far, not all shown
STEP 07 hints
   ok  hint 1 names #2 and 2 lost; hint 2: 4 + 2 × 1 = 6 against 8
STEP 08 self_loss
   ok  self loss after the first hit: no +6 even with the blow held; compared only
STEP 09 prefix
   ok  a lost point first: neither hit adds
STEP 10 zero
   ok  a blow fully held (0): Seeing Through unused, +6
STEP 11 counter
   ok  a counter does not count; the next own hit +6
STEP 12 miss
   ok  an own miss does not count; the next own hit +6
STEP 13 multi
   ok  three segments count once
STEP 14 tail
   ok  one more blow of 1: Seeing Through spent, 1 lost
STEP 15 resend
   ok  send again twice: the gain shows once (+3, +6, 9 in all)
STEP 16 undo
   ok  step back three times: two shown, replayed from the start, Seeing Through still used once
STEP 17 focus
   ok  keyboard: the pick, the guess, Next, then Send again after Reveal all
STEP 18 leave
   ok  Back: the window goes, focus back on the opener
STEP 19 reopen
   ok  open again: a fresh start (goal folded, nothing picked)
STEP 20 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 20 steps · 0 mismatches
exit 0
```

