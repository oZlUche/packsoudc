# P07-T31 `--replay` 输出（中、英）

## zh

```

STEP 01 open
   ok  window open: 08S3, appraisal unused, four pieces, the original took A 0, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 shown
   ok  A 0 shown: take or keep, appraisal used, nothing changed yet
STEP 04 refused
   ok  refused with 08S3: one more piece only, first results given up on switch
STEP 05 preview
   ok  C 0 chosen: the draw's size only, no result shown, still refused
STEP 06 redraw
   ok  A kept, every first result given up, C took one new result: met
STEP 07 take_first
   ok  A 0 taken: A changed, not met
STEP 08 keep_end
   ok  keep and end: nothing changed, nothing left to switch
STEP 09 twice
   ok  refused twice: ended, nothing back
STEP 10 hints
   ok  hint 1: stopped after the refusal; hint 2: another piece by id
STEP 11 early
   ok  before a refusal no switch key is offered
STEP 12 same
   ok  the same piece: refused, still refused state
STEP 13 mail
   ok  the chain mail: refused (trunk)
STEP 14 resend
   ok  the same confirm after the switch: nothing recorded
STEP 15 save
   ok  read back while refused: the same choice, appraisal still used
STEP 16 chapter
   ok  chapter change: the refusal closes, no new appraisal
STEP 17 full
   ok  all three cards: two first results given up, C on the original weights, one result (compared only)
STEP 18 no_s3
   ok  no Another piece: a refusal ends it
STEP 19 alone
   ok  no second qualified piece: nothing to switch to
STEP 20 stale
   ok  an older copy's callback: refused, the new copy unchanged
STEP 21 undo
   ok  step back: C's result shown again
STEP 22 focus
   ok  keyboard: piece, slot, appraise → take, keep → end, sample chip
STEP 23 leave
   ok  Back: the window goes, focus back on the opener
STEP 24 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 25 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 25 steps · 0 mismatches
```

## en

```

STEP 01 open
   ok  window open: 08S3, appraisal unused, four pieces, the original took A 0, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 shown
   ok  A 0 shown: take or keep, appraisal used, nothing changed yet
STEP 04 refused
   ok  refused with 08S3: one more piece only, first results given up on switch
STEP 05 preview
   ok  C 0 chosen: the draw's size only, no result shown, still refused
STEP 06 redraw
   ok  A kept, every first result given up, C took one new result: met
STEP 07 take_first
   ok  A 0 taken: A changed, not met
STEP 08 keep_end
   ok  keep and end: nothing changed, nothing left to switch
STEP 09 twice
   ok  refused twice: ended, nothing back
STEP 10 hints
   ok  hint 1: stopped after the refusal; hint 2: another piece by id
STEP 11 early
   ok  before a refusal no switch key is offered
STEP 12 same
   ok  the same piece: refused, still refused state
STEP 13 mail
   ok  the chain mail: refused (trunk)
STEP 14 resend
   ok  the same confirm after the switch: nothing recorded
STEP 15 save
   ok  read back while refused: the same choice, appraisal still used
STEP 16 chapter
   ok  chapter change: the refusal closes, no new appraisal
STEP 17 full
   ok  all three cards: two first results given up, C on the original weights, one result (compared only)
STEP 18 no_s3
   ok  no Another piece: a refusal ends it
STEP 19 alone
   ok  no second qualified piece: nothing to switch to
STEP 20 stale
   ok  an older copy's callback: refused, the new copy unchanged
STEP 21 undo
   ok  step back: C's result shown again
STEP 22 focus
   ok  keyboard: piece, slot, appraise → take, keep → end, sample chip
STEP 23 leave
   ok  Back: the window goes, focus back on the opener
STEP 24 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 25 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 25 steps · 0 mismatches
```
