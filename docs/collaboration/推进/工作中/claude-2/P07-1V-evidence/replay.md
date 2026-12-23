# P07-1V 自动重放记录

代码 `2a4d9c97e`（核心与 `2f5d17819` 相同，只多了右栏跟随结果的滚动）。命令：`PACKSDC_TEXT_SIZE=<档> xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_faithless_scout.gd -- --replay --shot=<目录> --lang=<zh|en>`。

| 语言 | 字号 | 步数 | 不符 | 退出码 | SCRIPT ERROR |
|---|---|---|---|---|---|
| zh | small | 20 | 0 | 0 | 0 |
| zh | medium | 20 | 0 | 0 | 0 |
| zh | large | 20 | 0 | 0 | 0 |
| en | small | 20 | 0 | 0 | 0 |
| en | medium | 20 | 0 | 0 | 0 |
| en | large | 20 | 0 | 0 | 0 |

## zh medium 逐步输出

```
STEP 01 open
   ok  explicit faithless, the opening pick as usual; Hiding Place not taken; next to the spawn: marksman and pit viper (normal), flame wolf (elite only)
STEP 02 slot_6
   ok  level 6 slot: four cards to settle (Negotiation, Hiding Place, Haggle, Peek), four rules only
STEP 03 preview_hide
   ok  click Hiding Place: the bag keeps a gap now, every fight start looks again; nothing spent
STEP 04 take_hide
   ok  take Hiding Place: level 6 spent on it; the bag's two gaps count once: it works
STEP 05 slot_12
   ok  level 12 slot: Hiding Place taken, Peek still open
STEP 06 take_scout
   ok  take Peek on level 12 (two slots, two cards)
STEP 07 target
   ok  choose the marksman: Peek's price before paying (countdown 60 to 59)
STEP 08 drop
   ok  cancel: nothing spent, nothing tried
STEP 09 peek
   ok  Peek: 1 map time paid the real way (countdown 60 to 59), the first 4 s: you strike first at 0.9 s, first stamina miss not seen, first Health lost at 1.0 s; no ambush, no item state touched
STEP 10 fight
   ok  practice fight start at the marksman: Hiding Place works, his first hit (8) all taken, first Health lost 2.0 s instead of 1.0 s; no map time, no ambush
STEP 11 fill
   ok  put the bandage into the gap (constructed): no bag keeps a 2x2 of its own, the one two bags make does not count
STEP 12 again
   ok  look at the marksman again: free, the first estimate, the bag has changed since
STEP 13 fight_filled
   ok  fight start again with the gap filled: Hiding Place does nothing, first Health lost at his first hit
STEP 14 unfill
   ok  put the bandage back: the gap is there again
STEP 15 reload
   ok  save and load: the cards, the Peek made this chapter and the map time as they were
STEP 16 again_reload
   ok  after loading, the marksman again: still the first estimate, free, the bag as it was
STEP 17 chapter
   ok  next chapter (constructed): the marksman can be peeked at again (one try a fight a chapter)
STEP 18 peek_viper
   ok  Peek at the pit viper: 1 map time, you strike first, first Health lost at 1.6 s
STEP 19 fight_viper
   ok  fight start at the pit viper: two fangs at the same moment, Hiding Place takes the first (all of it), the second still costs Health then (2 hits at 1.6 s)
STEP 20 close
   ok  closing drops the copy and the record
   ok  sample untouched (level, random stream, seed, faith, coins, Vitality, bag and item states, ambush, map clock, spot)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (48 before)
REPLAY OK · 20 steps · 0 mismatches
```

## en large 逐步输出

```
STEP 01 open
   ok  explicit faithless, the opening pick as usual; Hiding Place not taken; next to the spawn: marksman and pit viper (normal), flame wolf (elite only)
STEP 02 slot_6
   ok  level 6 slot: four cards to settle (Negotiation, Hiding Place, Haggle, Peek), four rules only
STEP 03 preview_hide
   ok  click Hiding Place: the bag keeps a gap now, every fight start looks again; nothing spent
STEP 04 take_hide
   ok  take Hiding Place: level 6 spent on it; the bag's two gaps count once: it works
STEP 05 slot_12
   ok  level 12 slot: Hiding Place taken, Peek still open
STEP 06 take_scout
   ok  take Peek on level 12 (two slots, two cards)
STEP 07 target
   ok  choose the marksman: Peek's price before paying (countdown 60 to 59)
STEP 08 drop
   ok  cancel: nothing spent, nothing tried
STEP 09 peek
   ok  Peek: 1 map time paid the real way (countdown 60 to 59), the first 4 s: you strike first at 0.9 s, first stamina miss not seen, first Health lost at 1.0 s; no ambush, no item state touched
STEP 10 fight
   ok  practice fight start at the marksman: Hiding Place works, his first hit (8) all taken, first Health lost 2.0 s instead of 1.0 s; no map time, no ambush
STEP 11 fill
   ok  put the bandage into the gap (constructed): no bag keeps a 2x2 of its own, the one two bags make does not count
STEP 12 again
   ok  look at the marksman again: free, the first estimate, the bag has changed since
STEP 13 fight_filled
   ok  fight start again with the gap filled: Hiding Place does nothing, first Health lost at his first hit
STEP 14 unfill
   ok  put the bandage back: the gap is there again
STEP 15 reload
   ok  save and load: the cards, the Peek made this chapter and the map time as they were
STEP 16 again_reload
   ok  after loading, the marksman again: still the first estimate, free, the bag as it was
STEP 17 chapter
   ok  next chapter (constructed): the marksman can be peeked at again (one try a fight a chapter)
STEP 18 peek_viper
   ok  Peek at the pit viper: 1 map time, you strike first, first Health lost at 1.6 s
STEP 19 fight_viper
   ok  fight start at the pit viper: two fangs at the same moment, Hiding Place takes the first (all of it), the second still costs Health then (2 hits at 1.6 s)
STEP 20 close
   ok  closing drops the copy and the record
   ok  sample untouched (level, random stream, seed, faith, coins, Vitality, bag and item states, ambush, map clock, spot)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (48 before)
REPLAY OK · 20 steps · 0 mismatches
```
