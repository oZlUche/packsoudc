# P07-T38 自动回放（可测 4d0e0a8f5）

```
godot --headless --path . --script res://tools/p07/p07_trial_soil.gd -- --replay --lang=zh|en   # 两次退出码 0
```

## zh

```
STEP 01 open
   ok  window open: 06S3 held, 20 gold, nothing counts, no target, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 keep
   ok  keep, no n2: the black bean 3, gold 16, not yet (cabbage)
STEP 04 keep_wild
   ok  keep, n2 by hand: one kind once, 3
STEP 05 move
   ok  move, no n2: the bean lapses, the cabbage 3, the bought bean still held
STEP 06 move_wild
   ok  move, n2 by hand: 6, met
STEP 07 preview
   ok  preview, no n2: the bought bean lapses, the bean kind stops counting, apart; nothing changed
STEP 08 preview_wild
   ok  preview, n2 by hand: the bought bean lapses, no kind stops counting, 3 → 6
STEP 09 cancel
   ok  cancel: nothing spent, the target stays, the deal still open, the 2 gold of the deal not refunded
STEP 10 refuse_ore
   ok  the iron ore of the same deal: refused, nothing changed
STEP 11 refuse_own
   ok  the black bean brought along: refused
STEP 12 refuse_last
   ok  the black bean of the deal before: refused
STEP 13 refuse_walk
   ok  walked away, then the soil: refused
STEP 14 no_card
   ok  no card: refused, the deal's 2 gold stays spent
STEP 15 again
   ok  the soil again on the same deal: refused
STEP 16 resend
   ok  the same soil again: the first result
STEP 17 old
   ok  a soil sent before the step back: refused
STEP 18 ground
   ok  put down 3, picked up 6 (the same piece)
STEP 19 end
   ok  chapter's end: the soil was this chapter's; 0
STEP 20 sell
   ok  sold after the undo: the cabbage gone, 3, 17 gold
STEP 21 hints
   ok  hint 1: the cabbage, 3 short; hint 2: the sources
STEP 22 deal
   ok  When does a deal end: 6 refusals and two timelines
STEP 23 undo
   ok  step back: the last soil undone, the target back on the bean
STEP 24 focus
   ok  keyboard: trade key, piece chip, soil moves to resend, plan chip keep the focus
STEP 25 leave
   ok  Back: the window goes, focus back on the opener
STEP 26 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 27 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 27 steps · 0 mismatches
```

## en

```
STEP 01 open
   ok  window open: 06S3 held, 20 gold, nothing counts, no target, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 keep
   ok  keep, no n2: the black bean 3, gold 16, not yet (cabbage)
STEP 04 keep_wild
   ok  keep, n2 by hand: one kind once, 3
STEP 05 move
   ok  move, no n2: the bean lapses, the cabbage 3, the bought bean still held
STEP 06 move_wild
   ok  move, n2 by hand: 6, met
STEP 07 preview
   ok  preview, no n2: the bought bean lapses, the bean kind stops counting, apart; nothing changed
STEP 08 preview_wild
   ok  preview, n2 by hand: the bought bean lapses, no kind stops counting, 3 → 6
STEP 09 cancel
   ok  cancel: nothing spent, the target stays, the deal still open, the 2 gold of the deal not refunded
STEP 10 refuse_ore
   ok  the iron ore of the same deal: refused, nothing changed
STEP 11 refuse_own
   ok  the black bean brought along: refused
STEP 12 refuse_last
   ok  the black bean of the deal before: refused
STEP 13 refuse_walk
   ok  walked away, then the soil: refused
STEP 14 no_card
   ok  no card: refused, the deal's 2 gold stays spent
STEP 15 again
   ok  the soil again on the same deal: refused
STEP 16 resend
   ok  the same soil again: the first result
STEP 17 old
   ok  a soil sent before the step back: refused
STEP 18 ground
   ok  put down 3, picked up 6 (the same piece)
STEP 19 end
   ok  chapter's end: the soil was this chapter's; 0
STEP 20 sell
   ok  sold after the undo: the cabbage gone, 3, 17 gold
STEP 21 hints
   ok  hint 1: the cabbage, 3 short; hint 2: the sources
STEP 22 deal
   ok  When does a deal end: 6 refusals and two timelines
STEP 23 undo
   ok  step back: the last soil undone, the target back on the bean
STEP 24 focus
   ok  keyboard: trade key, piece chip, soil moves to resend, plan chip keep the focus
STEP 25 leave
   ok  Back: the window goes, focus back on the opener
STEP 26 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 27 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 27 steps · 0 mismatches
```
