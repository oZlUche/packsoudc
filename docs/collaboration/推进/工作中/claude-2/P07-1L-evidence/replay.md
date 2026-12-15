# P07-1L 自动重放输出（中文 · 中号）

代码 `6751ed841`。命令：

```
PACKSDC_TEXT_SIZE=medium xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_pool_draw.gd -- --replay --shot=<目录> --lang=zh
```

退出码 0。中英 × 小中大六遍的步骤和断言输出逐行相同（只差截图路径），无截图的 `--replay` 也一样。截图行已去掉。每次抽完打印种子、禁用来源、原样例抽牌计数，以及两边的实际 ID、可抽张数、剩余重选次数和逐批核对结果。

```
SAMPLE fresh · seed 1 · level 4 · draws 0 · rerolls 2 · normal pool 25
STEP 01 start
   ok  fresh sample, nothing banned, nothing drawn, badge says practice only and this sample only
STEP 02 pick_hit
   ok  draft bans god_earth_heavy, still nothing drawn (choosing never draws)
STEP 03 draw_hit
   seed 1 · ban god_earth_heavy (from draft) · sample draws 0
   default god_earth_heavy, card_regen, card_vitality  (pool 25, rerolls left 2, check clean)
   banned  god_earth_jade, card_regen, card_vitality  (pool 24, rerolls left 2, check clean)
   ok  group 1: default shows god_earth_heavy, the banned side does not and names what came instead
   ok  both batches pass the checks, default equals a never-opened control
   ok  every card shows its effect
   ok  removals untouched on both copies, the ban is the draft's
STEP 04 reroll
   seed 1 · ban god_earth_heavy (from draft) · sample draws 0
   default god_earth_thick, god_earth_strive, god_earth_gem  (pool 25, rerolls left 1, check clean)
   banned  god_earth_thick, god_earth_strive, god_earth_dig  (pool 24, rerolls left 1, check clean)
   ok  both sides rerolled once more (1 left each), before / after shown
   ok  both batches pass the checks (banned card never back), default equals the control
STEP 05 fold
   ok  folded: result kept, not shown
STEP 06 unfold
   ok  unfolded: the same result again
STEP 07 reroll_2
   seed 1 · ban god_earth_heavy (from draft) · sample draws 0
   default god_earth_sisyphus, god_earth_grounded, card_stamina_flat  (pool 25, rerolls left 0, check clean)
   banned  god_earth_sisyphus, god_earth_gem, card_rest  (pool 24, rerolls left 0, check clean)
   ok  both sides rerolled once more (0 left each), before / after shown
   ok  both batches pass the checks (banned card never back), default equals the control
STEP 08 reroll_none
   ok  no reroll left: refused with the reason, neither side changed
STEP 09 retry
   ok  start over drops both sides, draft kept
STEP 10 redraw
   seed 1 · ban god_earth_heavy (from draft) · sample draws 0
   default god_earth_heavy, card_regen, card_vitality  (pool 25, rerolls left 2, check clean)
   banned  god_earth_jade, card_regen, card_vitality  (pool 24, rerolls left 2, check clean)
   ok  drawing again starts from the sample: same first batch
STEP 11 pick_same
   ok  another card replaces the draft and drops both sides
STEP 12 draw_same
   seed 1 · ban god_earth_gem (from draft) · sample draws 0
   default god_earth_heavy, card_regen, card_vitality  (pool 25, rerolls left 2, check clean)
   banned  god_earth_heavy, card_regen, card_vitality  (pool 24, rerolls left 2, check clean)
   ok  group 2: god_earth_gem not in the default batch, both sides identical and the page says so
STEP 13 restore
   ok  restore default: no ban, both sides dropped
STEP 14 to_no_rerolls
   ok  sample switched: nothing drawn, no ban
STEP 15 draw_nr
   seed 1 · ban none (from draft) · sample draws 0
   default god_earth_heavy, card_regen, card_vitality  (pool 25, rerolls left 0, check clean)
   banned  god_earth_heavy, card_regen, card_vitality  (pool 25, rerolls left 0, check clean)
   ok  no ban: both sides identical, default equals the control
STEP 16 reroll_nr
   ok  no reroll left: refused with the reason, neither side changed
STEP 17 to_last
   ok  one earth card left: nothing may be banned, default still drawable
STEP 18 last_protected
   ok  the last earth card is protected, draft unchanged
STEP 19 draw_last
   seed 1 · ban none (from draft) · sample draws 0
   default card_rest, card_hp_flat, god_earth_camp  (pool 10, rerolls left 2, check clean)
   banned  card_rest, card_hp_flat, god_earth_camp  (pool 10, rerolls left 2, check clean)
   ok  default result only: both sides identical
STEP 20 to_dealt
   ok  dealt: read only (dealt), trial draw refused, nothing made
STEP 21 to_qual
   ok  qual: read only (qual), trial draw refused, nothing made
STEP 22 to_generic
   ok  generic: read only (generic), trial draw refused, nothing made
STEP 23 to_repick
   ok  repick: read only (repick), trial draw refused, nothing made
STEP 24 to_select
   ok  select: read only (special), trial draw refused, nothing made
STEP 25 to_faithless
   ok  faithless: read only (not_earth), trial draw refused, nothing made
STEP 26 unknown
   ok  unknown id refused, draft unchanged
STEP 27 back_fresh
   seed 1 · ban god_earth_heavy (from draft) · sample draws 0
   default god_earth_heavy, card_regen, card_vitality  (pool 25, rerolls left 2, check clean)
   banned  god_earth_jade, card_regen, card_vitality  (pool 24, rerolls left 2, check clean)
   ok  back on the fresh sample: the same group 1 batch again
STEP 28 close
   ok  closing drops the draft and both copies
   ok  sample level state, run random streams, faith and rerolls untouched
   ok  global random stream untouched
   ok  pre-run BAN scope still empty
   ok  item uid counter untouched
   ok  files under user:// untouched
REPLAY OK · 28 steps · 0 mismatches
```
