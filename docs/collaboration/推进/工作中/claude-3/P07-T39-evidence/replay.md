# P07-T39 自动回放（可测 6430e6885）

```
godot --headless --path . --script res://tools/p07/p07_trial_graft_offer.gd -- --replay --lang=zh|en   # 两次退出码 0
```

## zh

```
STEP 01 open
   ok  window open: 06S4 held, three pieces, nothing counts, no target, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 none
   ok  n2 unused: one kind, 3, the pear missing
STEP 04 use
   ok  a fresh black bean for the pear: 6, met, one given
STEP 05 own
   ok  the brought black bean as the cost: refused, nothing given, the chance stays
STEP 06 same
   ok  a black bean as the target: refused
STEP 07 aim_fresh
   ok  a fresh bean as the target: refused
STEP 08 preview
   ok  preview at n1: the datura given, the pear stops counting, the pomelo new, apart; 12 → 9; nothing changed
STEP 09 cancel
   ok  cancel: 12 stays, the pear still the target
STEP 10 swap
   ok  swap confirmed: 9, the datura given, the pear held but not counted
STEP 11 plain
   ok  o1 opens no harvest: the leave key is off, a swap is refused
STEP 12 counted
   ok  the pear (counted already) as the target: refused
STEP 13 again
   ok  a second swap on the same harvest: refused
STEP 14 resend
   ok  the same swap again: the first result
STEP 15 old
   ok  a swap sent before the step back: refused
STEP 16 end
   ok  chapter's end: nothing carries over, 0
STEP 17 hints
   ok  hint 1: the pear; hint 2: what can be given and aimed
STEP 18 cost
   ok  The cost of a second swap: preview, confirm, cancel, 6 refusals and the read backs
STEP 19 undo
   ok  step back: the swap undone, the bean back
STEP 20 focus
   ok  keyboard: route key, piece chip, swap moves to resend, comparison key keep the focus
STEP 21 leave
   ok  Back: the window goes, focus back on the opener
STEP 22 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 23 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 23 steps · 0 mismatches
```

## en

```
STEP 01 open
   ok  window open: 06S4 held, three pieces, nothing counts, no target, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 none
   ok  n2 unused: one kind, 3, the pear missing
STEP 04 use
   ok  a fresh black bean for the pear: 6, met, one given
STEP 05 own
   ok  the brought black bean as the cost: refused, nothing given, the chance stays
STEP 06 same
   ok  a black bean as the target: refused
STEP 07 aim_fresh
   ok  a fresh bean as the target: refused
STEP 08 preview
   ok  preview at n1: the datura given, the pear stops counting, the pomelo new, apart; 12 → 9; nothing changed
STEP 09 cancel
   ok  cancel: 12 stays, the pear still the target
STEP 10 swap
   ok  swap confirmed: 9, the datura given, the pear held but not counted
STEP 11 plain
   ok  o1 opens no harvest: the leave key is off, a swap is refused
STEP 12 counted
   ok  the pear (counted already) as the target: refused
STEP 13 again
   ok  a second swap on the same harvest: refused
STEP 14 resend
   ok  the same swap again: the first result
STEP 15 old
   ok  a swap sent before the step back: refused
STEP 16 end
   ok  chapter's end: nothing carries over, 0
STEP 17 hints
   ok  hint 1: the pear; hint 2: what can be given and aimed
STEP 18 cost
   ok  The cost of a second swap: preview, confirm, cancel, 6 refusals and the read backs
STEP 19 undo
   ok  step back: the swap undone, the bean back
STEP 20 focus
   ok  keyboard: route key, piece chip, swap moves to resend, comparison key keep the focus
STEP 21 leave
   ok  Back: the window goes, focus back on the opener
STEP 22 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 23 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 23 steps · 0 mismatches
```
