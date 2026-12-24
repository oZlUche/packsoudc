# P07-T10 重放（`--replay --lang=zh`，20 步）

```
STEP 01 open
   ok  window open: first roll 35–50%, at 8, 5 left, goal folded, nothing judged
STEP 02 goal
   ok  Try it: the goal line shows
STEP 03 plain
   ok  as it is: road 3, no extra, judged once, nothing: not found
STEP 04 pocket
   ok  pockets first: the line shows the pay; found; no second try offered; 1 more: met
STEP 05 late_wait
   ok  waiting for the miss here: pays 1, still nothing: not found
STEP 06 wait_sample
   ok  first over 50%, second under 20%: wait for the miss, pay 1, found: met
STEP 07 both_hints
   ok  both: found but 2 more: over time; two hint levels
STEP 08 dry
   ok  both miss: no third try; not found and over time at once
STEP 09 lucky
   ok  found as it is: nothing spent, met; both sides found the same batch
STEP 10 walk
   ok  walk to 5 stops where it landed at 4; stopped, 5 not reached
STEP 11 detour_pocket
   ok  pockets over first visits 9 and 5 stay set; 4 then refused (no time)
STEP 12 third
   ok  two finds before: this is the third
STEP 13 full
   ok  three finds: pockets grey and refused; no chance by the real reason
STEP 14 empty
   ok  empty pool: judged and paid, nothing to find
STEP 15 tight
   ok  just enough time: pockets and again refused (no time), letting it be is free; extra 0, 0 left
STEP 16 cancel
   ok  cancel pockets: free; a second cancel refused
STEP 17 undo
   ok  undo three times: back at 4, the empty return waiting again, no result
STEP 18 leave
   ok  Back: the window goes, focus back on the opener
STEP 19 reenter
   ok  open again: a fresh start (at 8, goal folded, nothing judged)
STEP 20 close
   ok  Esc closes it, focus back on the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before)
REPLAY OK · 20 steps · 0 mismatches
```
