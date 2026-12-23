# P07-1I 自动重放（中文 · 中字号）

命令：`PACKSDC_TEXT_SIZE=medium xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_choices.gd -- --replay --shot=<dir> --lang=zh`，代码 `136e8e590`，退出 0。

```text
STEP 01 start
   ok  opening sample: earth slot, badge says practice only, nothing chosen
   opening qual: batch [&"god_earth_rock", &"god_earth_light", &"god_earth_pillar"], pool 10 ids, outside [], hidden []
   ok  batch = the run's real offer, inside the drawable earth cards
STEP 02 look_a
   ok  look god_earth_rock: preview shown, nothing spent
STEP 03 look_b
   ok  look god_earth_pillar: switches the preview (compare back and forth)
STEP 04 look_b_again
   ok  second click on god_earth_pillar hides it
STEP 05 look_a2
   ok  back on god_earth_rock, the batch and draw counter as before
STEP 06 stale
   ok  a card that is not in the batch is refused
STEP 07 confirm_a
   ok  confirm takes god_earth_rock for real in the practice
STEP 08 confirm_again
   ok  a second confirm is refused, still one card
STEP 09 move_out
   ok  twin blades to the edge: pillar -> ground, listed as changed
STEP 10 illegal
   ok  longsword off the board edge refused, layout unchanged
STEP 11 keep
   ok  keep: layout back to confirm time, nothing changed
STEP 12 move_in
   ok  longsword to the edge: pillar -> ground
STEP 13 retry
   ok  start over: same start layout, same batch, choice back
STEP 14 same_level
   same_level normal: batch [&"god_earth_dig", &"card_next_search", &"card_vitality"], pool 30 ids, outside [], hidden []
   ok  same level: the regular pick comes first
   ok  after it, the earth slot of the same level
STEP 15 upgrade
   upgrade qual: batch [&"god_earth_rock_up", &"god_earth_light", &"god_earth_pillar"], pool 10 ids, outside [], hidden []
   ok  upgrades drawable only with their base taken
   ok  rock upgrade taken: quals() shows the upgrade
STEP 16 pillar
   pillar normal: batch [&"god_earth_grounded", &"card_regen", &"card_weapon_cost"], pool 31 ids, outside [], hidden []
   ok  pillar taken: pillar_sky drawable, without pillar it is not
STEP 17 exhausted
   exhausted generic: batch [&"card_stamina_flat", &"card_crit_damage", &"card_next_search"], pool 14 ids, outside [], hidden []
   ok  every earth card taken: the slot offers generic cards
STEP 18 select
   ok  select owed first: shown as select, not an earth slot, confirm refused
STEP 19 close
   ok  closing drops the practice and the window
   ok  sample runs untouched (level state, board, run streams)
   ok  item uid counter untouched
   ok  global random stream untouched
REPLAY OK · 19 steps · 0 mismatches
```
