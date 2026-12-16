# P07-1T 自动重放记录

代码 `623894f38`，Godot 4.7.1，隔离 XDG 与 TMPDIR。

```
godot --headless --path . --script res://tools/p07/p07_faithless_choice.gd -- --replay --lang=zh   # 退出码 0
godot --headless --path . --script res://tools/p07/p07_faithless_choice.gd -- --replay --lang=en   # 退出码 0
PACKSDC_TEXT_SIZE=<small|medium|large> xvfb-run -a godot --path . --rendering-driver opengl3 \
    --script res://tools/p07/p07_faithless_choice.gd -- --replay --shot=<dir> --lang=<zh|en>
```

## 截图版六次（中英 × 小中大）

```
zh small EXIT=0 SE=0 REPLAY OK · 22 steps · 0 mismatches
zh medium EXIT=0 SE=0 REPLAY OK · 22 steps · 0 mismatches
zh large EXIT=0 SE=0 REPLAY OK · 22 steps · 0 mismatches
en small EXIT=0 SE=0 REPLAY OK · 22 steps · 0 mismatches
en medium EXIT=0 SE=0 REPLAY OK · 22 steps · 0 mismatches
en large EXIT=0 SE=0 REPLAY OK · 22 steps · 0 mismatches
```

每次 21 张图（1600×1000），这里缩成 960 宽：中文中号、英文大号整套，其余四档各留 03 预览和 13 讨个价开着两张。

## 无头重放 · 中文（逐步断言）

```
SAMPLE andreus · seed 7 · faith '' · level 1 · coins 300 · ambush 3 · bag bag_leather 13, bag_leather 13, fire_crystal_low 7, clay_figure 18, fine_fur 18
STEP 01 open
   ok  Andreus, no god, explicit faithless (practice); the opening pick keeps the original path; no ransom yet
STEP 02 slot_6
   ok  next qual slot: level 6, character cards open (Negotiation, Haggle), six cards rules only, three real generic cards
STEP 03 preview
   ok  click Negotiation: what it gives now and next; nothing spent
STEP 04 cancel
   ok  cancel: the preview goes, the slot is still there
STEP 05 take_neg
   ok  take Negotiation: the level 6 slot is spent on it, the generic cards go
STEP 06 ransom_1
   ok  a ransom (constructed lost fight, the real offer): the total, purse, ambush, the bag goods as tray keys, the four ways
STEP 07 tray_1
   ok  the broken crystal on the tray (valued broken: 7): Negotiation counts it 1.5 times (+3), 20 coins to add
STEP 08 pay_1
   ok  deal: the crystal goes, the coins owed are paid, no ambush spent
STEP 09 slot_12
   ok  normal picks on the way as usual, next qual slot level 12, Haggle open, Negotiation taken
STEP 10 take_haggle
   ok  take Haggle on the level 12 slot (two slots, two cards)
STEP 11 ransom_2
   ok  a ransom (constructed lost fight, the real offer): the total, purse, ambush, the bag goods as tray keys, the four ways
STEP 12 tray_2
   ok  the clay figure on the tray: Negotiation's extra stops at 25% of the total (+7, not +9)
STEP 13 haggle_on
   ok  haggle on: one ambush use covers 40% (12); both cards together, 7 over: no change
STEP 14 haggle_off
   ok  haggle withdrawn: nothing spent, the coins owed come back
STEP 15 pay_2
   ok  haggle on again and deal: one ambush use given (3 -> 2), no coins, the figure goes
STEP 16 reload
   ok  save and load: cards, slots, ransoms and haggles as they were
STEP 17 chapter
   ok  next chapter (constructed): chapter 2, cards and spent slots kept, nothing offered again
STEP 18 slot_18
   ok  level 18 slot: every card this practice settles is taken, generic cards only
STEP 19 take_generic
   ok  a generic card on the level 18 slot through the real pick
STEP 20 ransom_3
   ok  a ransom (constructed lost fight, the real offer): the total, purse, ambush, the bag goods as tray keys, the four ways
STEP 21 refuse
   ok  fur on the tray, haggle on, then refused: the fur stays in the bag, no coins, no ambush spent, not a deal
STEP 22 close
   ok  closing drops the copy and the record
   ok  sample untouched (level, random stream, seed, faith, coins, ransom, Vitality, bag, ambush)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (44 before)
REPLAY OK · 22 steps · 0 mismatches
```

## 无头重放 · English

```
SAMPLE andreus · seed 7 · faith '' · level 1 · coins 300 · ambush 3 · bag bag_leather 13, bag_leather 13, fire_crystal_low 7, clay_figure 18, fine_fur 18
STEP 01 open
   ok  Andreus, no god, explicit faithless (practice); the opening pick keeps the original path; no ransom yet
STEP 02 slot_6
   ok  next qual slot: level 6, character cards open (Negotiation, Haggle), six cards rules only, three real generic cards
STEP 03 preview
   ok  click Negotiation: what it gives now and next; nothing spent
STEP 04 cancel
   ok  cancel: the preview goes, the slot is still there
STEP 05 take_neg
   ok  take Negotiation: the level 6 slot is spent on it, the generic cards go
STEP 06 ransom_1
   ok  a ransom (constructed lost fight, the real offer): the total, purse, ambush, the bag goods as tray keys, the four ways
STEP 07 tray_1
   ok  the broken crystal on the tray (valued broken: 7): Negotiation counts it 1.5 times (+3), 20 coins to add
STEP 08 pay_1
   ok  deal: the crystal goes, the coins owed are paid, no ambush spent
STEP 09 slot_12
   ok  normal picks on the way as usual, next qual slot level 12, Haggle open, Negotiation taken
STEP 10 take_haggle
   ok  take Haggle on the level 12 slot (two slots, two cards)
STEP 11 ransom_2
   ok  a ransom (constructed lost fight, the real offer): the total, purse, ambush, the bag goods as tray keys, the four ways
STEP 12 tray_2
   ok  the clay figure on the tray: Negotiation's extra stops at 25% of the total (+7, not +9)
STEP 13 haggle_on
   ok  haggle on: one ambush use covers 40% (12); both cards together, 7 over: no change
STEP 14 haggle_off
   ok  haggle withdrawn: nothing spent, the coins owed come back
STEP 15 pay_2
   ok  haggle on again and deal: one ambush use given (3 -> 2), no coins, the figure goes
STEP 16 reload
   ok  save and load: cards, slots, ransoms and haggles as they were
STEP 17 chapter
   ok  next chapter (constructed): chapter 2, cards and spent slots kept, nothing offered again
STEP 18 slot_18
   ok  level 18 slot: every card this practice settles is taken, generic cards only
STEP 19 take_generic
   ok  a generic card on the level 18 slot through the real pick
STEP 20 ransom_3
   ok  a ransom (constructed lost fight, the real offer): the total, purse, ambush, the bag goods as tray keys, the four ways
STEP 21 refuse
   ok  fur on the tray, haggle on, then refused: the fur stays in the bag, no coins, no ambush spent, not a deal
STEP 22 close
   ok  closing drops the copy and the record
   ok  sample untouched (level, random stream, seed, faith, coins, ransom, Vitality, bag, ambush)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (44 before)
REPLAY OK · 22 steps · 0 mismatches
```
