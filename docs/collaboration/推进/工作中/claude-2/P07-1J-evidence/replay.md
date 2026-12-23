# P07-1J 自动重放输出（中文 · 中号）

代码 `9c4e7170c`（演练代码同 `bb7682021`，只多了逐批牌号和 user:// 文件核对）。命令：

```
PACKSDC_TEXT_SIZE=medium xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_convert.gd -- --replay --shot=<目录> --lang=zh
```

退出码 0。中英 × 小中大六遍输出相同（只差截图路径）。截图行已去掉，`draw` 行是那一步实际摆出的候选（重放总是拿第一张）。

```
STEP 01 start
   ok  earth sample: earth, brute the only target, nothing drawn, badge says practice
   ok  shows the earth cards, the kept generic cards, the earth guard on the shield and the used altar
STEP 02 look_brute
   ok  preview to brute: rock, its upgrade and two grounded go; 2 qual + 2 base redraws
   ok  preview keeps level, XP, generic cards, the four things and the altar; stops the shield's guard
   ok  the practice itself is unchanged: still earth, nothing drawn, guard still on
STEP 03 same_god
   ok  converting to the god followed now is refused, nothing changes
STEP 04 cancel
   ok  cancel hides the preview; the practice is as before
STEP 05 look_again
   ok  preview again: same answer
STEP 06 confirm
   ok  converted through the altar: brute now, converted once, 2 + 2 redraws owed
   ok  earth guard stopped, the four things and the used altar kept
   ok  converting drew nothing; the first draw is the redraw batch now on display
STEP 07 confirm_again
   ok  a second convert is refused with the altar's own words
STEP 08 repick_q1
   draw repick_qual: god_brute_deathfight, god_brute_blood, god_brute_burn  (took the first)
   ok  qual redraw: three brute quals
   ok  taken, owed now 3
STEP 09 repick_q2
   draw repick_qual: god_brute_pain, god_brute_hate, god_brute_cornered  (took the first)
   ok  qual redraw: three brute quals
   ok  taken, owed now 2
STEP 10 repick_b1
   draw repick_base: god_brute_regen, god_brute_laurel, god_brute_exert  (took the first)
   ok  base redraw: brute base cards only
STEP 11 repick_b2
   draw repick_base: god_brute_haste, god_brute_laurel, god_brute_sacrifice  (took the first)
   ok  base redraw: brute base cards only
   ok  done: same four things, nothing new, guard stopped, level and XP and altar as before, no changing back
   ok  generic cards kept, earth cards gone, four brute cards taken
   ok  the same as converting straight away without a preview (batches, level state, streams, wallet, items)
STEP 12 brute_earth
   ok  brute sample: three cards already on display, shown as they are, nothing drawn
STEP 13 look_earth
   ok  preview to earth: break + upgrade + the sacrificed qual = 3 qual, 2 base; one regular pick still owed
   ok  the cards on display are dropped and brute's progress cleared (preview only)
STEP 14 confirm_earth
   ok  converted to earth: brute's progress and the sacrificed qual folded into 6 picks owed
   ok  the old cards on display are gone; the batch now is a fresh earth qual draw
STEP 15 earth_q1
   draw repick_qual: god_earth_toil, god_earth_stone, god_earth_practice  (took the first)
   ok  first batch: earth quals
STEP 16 earth_rest
   draw repick_qual: god_earth_toil_up, god_earth_rock, god_earth_myriad  (took the first)
   draw repick_qual: god_earth_pillar, god_earth_practice, god_earth_train  (took the first)
   draw repick_base: god_earth_dig, god_earth_tunnel, god_earth_compress  (took the first)
   draw repick_base: god_earth_pillar_sky, god_earth_grounded, god_earth_quake  (took the first)
   draw normal: card_weapon_cost, god_earth_camp, god_earth_dig  (took the first)
   ok  then 2 qual, 2 base and the regular pick, in that order: [&"repick_qual", &"repick_qual", &"repick_base", &"repick_base", &"normal"]
   ok  every batch from the right cards (earth quals, earth bases, regular with an earth card)
   ok  done: the four things kept, level and altar as before
   ok  the same as converting straight away without a preview
STEP 17 retry
   ok  start over: brute again, the three cards on display back, not converted
STEP 18 faithless
   ok  faithless: the opening qual slot offers generic cards only
   ok  cannot convert, with the altar's words; god keys greyed
   ok  the faithless is never a target
STEP 19 faithless_pick
   draw generic: card_stamina_flat, card_crit_damage, card_next_search  (took the first)
   ok  generic card taken, nothing owed, still faithless
STEP 20 closed
   ok  convert node not reached: refused (no other unlocked god)
STEP 21 only_one
   ok  only earth opened: no target, refused
STEP 22 locked
   ok  not on the map: refused (cannot change faith now)
STEP 23 converted
   ok  converted already: refused (once per run)
STEP 24 close
   ok  closing drops the practice and the window
   ok  sample runs untouched (whole save form of every sample)
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (49 before, nothing written or added)
REPLAY OK · 24 steps · 0 mismatches
```
