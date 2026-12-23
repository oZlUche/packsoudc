# P07-T36 · 自动重放（真实键）

命令：`godot --headless --path . --script res://tools/p07/p07_trial_soup.gd -- --replay --lang=zh|en`，两种语言各 21 步、0 不符，退出码 0。下面是中文一份的原样输出。

```
STEP 01 open
   ok  window open: n4, 06S1 alone, three kinds, 9 shield, original 9, nothing done, goal folded
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 plain
   ok  no soup: opening 9, no soup cooked
STEP 04 one
   ok  06S1 alone, pear and berries: only the pumpkin counts, 3 shield, 6 short
STEP 05 keep
   ok  with 06P2: two kinds kept, 9 shield, met
STEP 06 gift
   ok  the given pear: refused, nothing deducted
STEP 07 order
   ok  berries first, then the pear: the same 9 and met
STEP 08 n2
   ok  two black beans of one kind: preview and confirm refuse, nothing deducted
STEP 09 regrow
   ok  the eaten pear (now a keep record) into the soup: refused
STEP 10 hints
   ok  hint 1: the soup is cooked, 6 short (one kind); hint 2: the order
STEP 11 cancel
   ok  preview before the confirm, then clear: nothing deducted
STEP 12 resend
   ok  the same confirm again: the first result, one fight
STEP 13 fought
   ok  a new confirm after the fight: refused
STEP 14 old
   ok  a confirm of the n4 copy sent after the switch: refused
STEP 15 quota
   ok  two kinds eaten first, then the soup: its kinds stop counting (9 shield)
STEP 16 drink
   ok  When is it drunk: ten rows and the quota line
STEP 17 undo
   ok  step back: the fight undone, the pieces back
STEP 18 focus
   ok  keyboard: piece chip, plan chip, cook moves to resend, sample chip keep the focus
STEP 19 leave
   ok  Back: the window goes, focus back on the opener
STEP 20 reopen
   ok  open again: a fresh start (goal folded, nothing done)
STEP 21 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 21 steps · 0 mismatches
```

en：

```
REPLAY OK · 21 steps · 0 mismatches
```
