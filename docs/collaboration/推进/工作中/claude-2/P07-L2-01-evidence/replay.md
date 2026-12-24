# P07-L2-01 自动重放记录

命令：`godot --headless --path . --script res://tools/p07/p07_hunt_split.gd -- --replay --lang=zh|en`（代码 `5e1957b67`），两种语言各 15 步，退出码 0。截图六组（中英 × 小中大）由同一重放加 `--shot` 在 `dd8679571` 上拍，之后只改了判定里主目标留空的分标校验，窗口不走这条路，重放在 `5e1957b67` 上重跑一致。

## 中文

```
STEP 1/15 start
   ok  opens at the borrowed foe, marked as practice; recommendation armor, split armor then recovery
   ok  three targets to choose from; Exposed is not one of them
STEP 2/15 a1_fight
   single { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 · 第 3 点 · 第一档：护甲 100 → 90 | 6.0 秒 · 第 6 点 · 第二档加深：护甲 90 → 80
   split { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 3.0 秒 · 第 3 点 · 第一档：护甲 100 → 90 | 6.0 秒 · 第 6 点 · 第二档改拆：恢复 10/秒 → 9/秒
   ok  original: armor 100 → 90 → 80 at points 3 and 6
   ok  split: armor once, then recovery's first stage instead
   战后：护甲 −20 / 战后：护甲 −10，恢复 −1/秒
   ok  after the fight, each apart: 战后：护甲 −20 against 战后：护甲 −10，恢复 −1/秒
   ok  the hint after the first stage, and the split's finding
STEP 3/15 a1_swap
   single { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 · 第 3 点 · 第一档：护甲 100 → 90 | 6.0 秒 · 第 6 点 · 第二档加深：护甲 90 → 80
   split { "primary": "regen", "secondary": "armor", "split": true, "reason": "" }: 3.0 秒 · 第 3 点 · 第一档：恢复 10/秒 → 9/秒 | 6.0 秒 · 第 6 点 · 第二档改拆：护甲 100 → 90
   ok  swapped: recovery first, then armor's first stage on full armor
STEP 4/15 a1_tempo
   single { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 · 第 3 点 · 第一档：护甲 100 → 90 | 6.0 秒 · 第 6 点 · 第二档加深：护甲 90 → 80
   split { "primary": "regen", "secondary": "tempo", "split": true, "reason": "" }: 3.0 秒 · 第 3 点 · 第一档：恢复 10/秒 → 9/秒 | 6.0 秒 · 第 6 点 · 第二档改拆：攻击节奏 【减速】×0 → 【减速】×3
   ok  recovery then attack tempo: Slow ×3 at the second stage, no weapon or shield named
STEP 5/15 a1_bare
   single { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 · 第 3 点 · 第一档：护甲 0 → 0（没有可少的） | 6.0 秒 · 第 6 点 · 第二档加深：护甲 0 → 0（没有可少的）
   split { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 3.0 秒 · 第 3 点 · 第一档：护甲 0 → 0（没有可少的） | 6.0 秒 · 第 6 点 · 第二档改拆：恢复 10/秒 → 9/秒
   ok  no armor left: both of the original's stages take nothing
   ok  the split's second stage really takes recovery: found
STEP 6/15 bare_swap
   single { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 3.0 秒 · 第 3 点 · 第一档：护甲 0 → 0（没有可少的） | 6.0 秒 · 第 6 点 · 第二档加深：护甲 0 → 0（没有可少的）
   split { "primary": "regen", "secondary": "armor", "split": true, "reason": "" }: 3.0 秒 · 第 3 点 · 第一档：恢复 10/秒 → 9/秒 | 6.0 秒 · 第 6 点 · 第二档改拆：护甲 0 → 0（没有可少的）
   ok  recovery then armor on no armor: switched, nothing to take, not a discovery
STEP 7/15 armored
   single { "primary": "armor", "secondary": "", "split": false, "reason": "no_split" }: 17.1 秒 · 第 3 点 · 第一档：护甲 0 → 0（没有可少的） | 19.8 秒 · 第 6 点 · 第二档加深：护甲 0 → 0（没有可少的）
   split { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 17.1 秒 · 第 3 点 · 第一档：护甲 0 → 0（没有可少的） | 19.8 秒 · 第 6 点 · 第二档改拆：恢复 10/秒 → 9/秒
   ok  real fight: hits absorbed by armor count no point; the first stage finds the armor already gone
   ok  real fight: the split's second stage goes to recovery: found
STEP 8/15 regen_tempo
   single { "primary": "regen", "secondary": "", "split": false, "reason": "no_split" }: 2.7 秒 · 第 3 点 · 第一档：恢复 10/秒 → 9/秒 | 5.4 秒 · 第 6 点 · 第二档加深：恢复 9/秒 → 8/秒
   split { "primary": "regen", "secondary": "tempo", "split": true, "reason": "" }: 2.7 秒 · 第 3 点 · 第一档：恢复 10/秒 → 9/秒 | 5.4 秒 · 第 6 点 · 第二档改拆：攻击节奏 【减速】×0 → 【减速】×3
   ok  original: recovery twice (10 → 8)
   ok  split: recovery once, then Slow
STEP 9/15 close
   single { "primary": "regen", "secondary": "", "split": false, "reason": "no_split" }: 2.7 秒 · 第 3 点 · 第一档：恢复 10/秒 → 9/秒 | 5.4 秒 · 第 6 点 · 第二档加深：恢复 9/秒 → 8/秒
   split { "primary": "regen", "secondary": "tempo", "split": true, "reason": "" }: 2.7 秒 · 第 3 点 · 第一档：恢复 10/秒 → 9/秒 | 5.4 秒 · 第 6 点 · 第二档改拆：攻击节奏 【减速】×0 → 【减速】×3
   ok  where the second stage goes changes how this fight ends (original 0 at 25.2 s, split -1 at 30.0 s)
STEP 10/15 short
   single { "primary": "regen", "secondary": "", "split": false, "reason": "no_split" }: 2.7 秒 · 第 3 点 · 第一档：恢复 1/秒 → 0/秒
   split { "primary": "regen", "secondary": "tempo", "split": true, "reason": "" }: 2.7 秒 · 第 3 点 · 第一档：恢复 1/秒 → 0/秒
   ok  the fight ends before the second stage: the same fight both ways
STEP 11/15 tempo_only
   ok  one target: no split keys, says so, the original still there
   single { "primary": "tempo", "secondary": "", "split": false, "reason": "no_split" }: 2.7 秒 · 第 3 点 · 第一档：攻击节奏 【减速】×0 → 【减速】×3 | 5.4 秒 · 第 6 点 · 第二档加深：攻击节奏 【减速】×3 → 【减速】×7
   split { "primary": "tempo", "secondary": "", "split": false, "reason": "no_split" }: 2.7 秒 · 第 3 点 · 第一档：攻击节奏 【减速】×0 → 【减速】×3 | 5.4 秒 · 第 6 点 · 第二档加深：攻击节奏 【减速】×3 → 【减速】×7
   ok  one target: the original fought, the split not set up
STEP 12/15 dummy
   ok  nothing to take apart: Exposed as the fallback only
   single { "primary": "exposed", "secondary": "", "split": false, "reason": "no_split" }: 2.7 秒 · 第 3 点 · 第一档：暴露 【易伤】×0 → 【易伤】×1 | 5.4 秒 · 第 6 点 · 第二档加深：暴露 【易伤】×1 → 【易伤】×2
   split { "primary": "exposed", "secondary": "", "split": false, "reason": "no_split" }: 2.7 秒 · 第 3 点 · 第一档：暴露 【易伤】×0 → 【易伤】×1 | 5.4 秒 · 第 6 点 · 第二档加深：暴露 【易伤】×1 → 【易伤】×2
   ok  the original on Exposed: Vulnerable stacks
STEP 13/15 hand_pick
   single { "primary": "regen", "secondary": "", "split": false, "reason": "no_split" }: 17.1 秒 · 第 3 点 · 第一档：恢复 10/秒 → 9/秒 | 19.8 秒 · 第 6 点 · 第二档加深：恢复 9/秒 → 8/秒
   split { "primary": "armor", "secondary": "regen", "split": true, "reason": "" }: 17.1 秒 · 第 3 点 · 第一档：护甲 0 → 0（没有可少的） | 19.8 秒 · 第 6 点 · 第二档改拆：恢复 10/秒 → 9/秒
   ok  the original with recovery picked by hand
STEP 14/15 restart
   ok  start over: nothing fought, choices back to the first ones
STEP 15/15 close_window
   ok  back closes the practice
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 15 steps · 0 mismatches
```

## English

```
STEP 1/15 start
   ok  opens at the borrowed foe, marked as practice; recommendation armor, split armor then recovery
   ok  three targets to choose from; Exposed is not one of them
STEP 2/15 a1_fight
   ok  original: armor 100 → 90 → 80 at points 3 and 6
   ok  split: armor once, then recovery's first stage instead
   After the fight: armor −20 / After the fight: armor −10, recovery −1/s
   ok  after the fight, each apart: After the fight: armor −20 against After the fight: armor −10, recovery −1/s
   ok  the hint after the first stage, and the split's finding
STEP 3/15 a1_swap
   ok  swapped: recovery first, then armor's first stage on full armor
STEP 4/15 a1_tempo
   ok  recovery then attack tempo: Slow ×3 at the second stage, no weapon or shield named
STEP 5/15 a1_bare
   ok  no armor left: both of the original's stages take nothing
   ok  the split's second stage really takes recovery: found
STEP 6/15 bare_swap
   ok  recovery then armor on no armor: switched, nothing to take, not a discovery
STEP 7/15 armored
   ok  real fight: hits absorbed by armor count no point; the first stage finds the armor already gone
   ok  real fight: the split's second stage goes to recovery: found
STEP 8/15 regen_tempo
   ok  original: recovery twice (10 → 8)
   ok  split: recovery once, then Slow
STEP 9/15 close
   ok  where the second stage goes changes how this fight ends (original 0 at 25.2 s, split -1 at 30.0 s)
STEP 10/15 short
   ok  the fight ends before the second stage: the same fight both ways
STEP 11/15 tempo_only
   ok  one target: no split keys, says so, the original still there
   ok  one target: the original fought, the split not set up
STEP 12/15 dummy
   ok  nothing to take apart: Exposed as the fallback only
   ok  the original on Exposed: Vulnerable stacks
STEP 13/15 hand_pick
   ok  the original with recovery picked by hand
STEP 14/15 restart
   ok  start over: nothing fought, choices back to the first ones
STEP 15/15 close_window
   ok  back closes the practice
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 15 steps · 0 mismatches
```
