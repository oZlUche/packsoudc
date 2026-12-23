# P07-1M 自动重放（中文中号，代码 5e472c5ac）

`PACKSDC_TEXT_SIZE=medium xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_layout.gd -- --replay --lang=zh --shot=<目录>`

中英 × 小中大六遍的 STEP 与断言行逐字相同（md5 898bf85651b1e67fbeaa19aae3339cca）。

```
     at: set_use_vsync (platform/linuxbsd/x11/gl_manager_x11.cpp:372)
     at: initialize (servers/audio/audio_server.cpp:258)
STEP 01 start
   RUN seed 1 · map free_mode · character andreus · kit standard · board 7x6 [1 bag_leather (0, 0) r0, 2 bag_leather (3, 0) r0, 3 bag_leather (0, 3) r0, 4 bag_leather (3, 3) r0, 5 shortsword (0, 0) r0, 6 salve (1, 0) r0, 7 bandage (2, 0) r0, 8 ration (3, 0) r0] · batch ["god_earth_rock", "god_earth_light", "god_earth_pillar"] · taken []
   ok  opening batch in dealt order, badge on, nothing shown, no earth card taken
   ok  practice board = the run's bag (same pieces, cells, rotations); restore off
STEP 02 look_rock
   gains [{ "uid": 5, "role": &"ground", "armor": 24, "sky": 0, "boons": 0 }, { "uid": 6, "role": &"ground", "armor": 8, "sky": 0, "boons": 0 }, { "uid": 7, "role": &"ground", "armor": 8, "sky": 0, "boons": 0 }, { "uid": 8, "role": &"ground", "armor": 8, "sky": 0, "boons": 0 }]
   ok  rock on the run's layout: short sword +24, salve / bandage / ration +8 (all on the edge)
   ok  a run that never opened the practice takes rock: the same numbers
STEP 03 look_light
   ok  light: no piece gets per-piece numbers, card text shown
STEP 04 look_light_again
   ok  light again hides it
STEP 05 look_rock_again
   ok  rock again: the same numbers from the same unpicked start
STEP 06 move_in
   sword { "uid": 5, "role_was": &"ground", "role": &"pillar", "was": { "role": &"ground", "armor": 24, "sky": 0, "boons": 0 }, "now": { "role": &"pillar", "armor": 0, "sky": 0, "boons": 0 }, "gained": false, "lost": true }
   ok  short sword inward: edge -> pillar layer, loses the rock armor
STEP 07 switch_pillar
   sword { "uid": 5, "role_was": &"ground", "role": &"pillar", "was": { "role": &"ground", "armor": 0, "sky": 0, "boons": 0 }, "now": { "role": &"pillar", "armor": 0, "sky": 0, "boons": 5 }, "gained": true, "lost": false }
   ok  pillar: layout kept; on the run's layout nobody, now the sword gets random boons
   ok  a run that never opened the practice takes pillar on this layout: the same numbers
STEP 08 rotate
   ok  rotate the sword in place: lying flat, still pillar
STEP 09 out_of_bounds
   ok  off the board edge refused, nothing moved
STEP 10 no_bag
   ok  a cell with no bag under it refused
STEP 11 overlap
   ok  ration onto the bandage: the bandage is pushed out of the bag (tray), listed
STEP 12 undo
   ok  undo: bandage and ration back
STEP 13 restore
   restore: board==start true · shown god_earth_pillar · key off true · same true · flash 已回到原来的摆法
   ok  restore: the run's layout again, pillar still shown, restore off
STEP 14 back
   ok  back: window gone, told once with "", focus back on the page, practice dropped
   ok  the run is as it was (same pick owed, same batch, same bag)
STEP 15 reopen
   ok  reopen: same batch, nothing shown, the run's layout
STEP 16 page_leave
   ok  the page leaves: window gone at once, told stale
STEP 17 stale_batch
   new batch ["god_earth_light", "god_earth_echo"]
   ok  live reroll under the window: closed at once, told stale
   ok  a card of the old batch that is in the new batch too is refused (stale)
STEP 18 stale_move
   ok  a piece moved in the live bag: closed at once, told stale
STEP 19 levelup
   RUN seed 1 · map free_mode · character andreus · kit standard · board 7x6 [1 bag_leather (0, 0) r0, 2 bag_leather (3, 0) r0, 3 bag_leather (0, 3) r0, 4 bag_leather (3, 3) r0, 5 shortsword (0, 0) r0, 6 salve (1, 0) r0, 7 bandage (2, 0) r0, 8 ration (3, 0) r0] · batch ["god_earth_practice", "god_earth_rock_up", "god_earth_sky"] · taken ["god_earth_rock", "god_earth_strive", "card_vitality", "card_hp_pct"]
   gains [{ "uid": 5, "role": &"ground", "armor": 24, "sky": 0, "boons": 0 }, { "uid": 6, "role": &"ground", "armor": 8, "sky": 0, "boons": 0 }, { "uid": 7, "role": &"ground", "armor": 8, "sky": 0, "boons": 0 }, { "uid": 8, "role": &"ground", "armor": 8, "sky": 0, "boons": 0 }]
   ok  levelup: the batch dealt, taken earth cards listed, the upgrade shown with its numbers
STEP 20 sky_dome
   salve { "uid": 6, "role_was": &"ground", "role": &"dome", "was": { "role": &"ground", "armor": 8, "sky": 0, "boons": 0 }, "now": { "role": &"dome", "armor": 0, "sky": 5, "boons": 0 }, "gained": true, "lost": true }
   ok  salve to the centre: dome layer, sky gives it true damage
STEP 21 short
   ok  short pool: two cards on show, both earth
STEP 22 stone
   ok  stone piece cannot move, and nothing can be dropped on it
STEP 23 shut
   normal: layout.normal
   ok  normal does not open (layout.normal), nothing added to the page
   not_dealt: layout.not_dealt
   ok  not_dealt does not open (layout.not_dealt), nothing added to the page
   select: layout.special
   ok  select does not open (layout.special), nothing added to the page
   repick: layout.repick
   ok  repick does not open (layout.repick), nothing added to the page
   generic: layout.generic
   ok  generic does not open (layout.generic), nothing added to the page
   faithless: layout.not_earth
   ok  faithless does not open (layout.not_earth), nothing added to the page
STEP 24 compare
   next batch with preview ["god_earth_practice", "god_earth_rock_up", "god_earth_sky"] · without ["god_earth_practice", "god_earth_rock_up", "god_earth_sky"]
   ok  previewed then picked = just picked: whole run (bag, level, rerolls, draws, streams) the same before and after
   ok  the next batch is the same
   ok  save and load: the same
STEP 25 close
   ok  closed
   ok  sample runs untouched (whole run through the save format)
   ok  item uid counter untouched
   ok  global random stream untouched
REPLAY OK · 25 steps · 0 mismatches
```
