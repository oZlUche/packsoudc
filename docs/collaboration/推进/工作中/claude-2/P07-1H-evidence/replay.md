# P07-1H 回放记录

命令（Godot 4.7.1，xvfb，opengl3）：`PACKSDC_TEXT_SIZE=<small|medium|large> xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_pool_preview.gd -- --replay --shot=<目录> --lang=<zh|en>`

## zh · small

```
STEP 01 start
   ok  default sample, nothing excluded, badge says preview only
   ok  options listed by name, compress protected because refine needs it
STEP 02 pick_a
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 03 again
   ok  second click cancels: default again
STEP 04 pick_a2
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 05 replace_b
   ok  another card replaces the draft (one at most)
STEP 06 restore
   ok  restore default gives the identical set
STEP 07 pick_b
   ok  draft back on god_earth_dig
STEP 08 protected
   ok  compress refused (refine still needs it), draft kept
STEP 09 to_prereq
   ok  prereq sample: god_earth_dig is still an option there, draft kept
STEP 10 refine
   ok  refine is an option once compress is taken
STEP 11 to_all_quals
   ok  all-quals sample: refine is not drawable there, draft dropped (never moved to another card)
STEP 12 old_id
   ok  unknown id refused, draft unchanged
STEP 13 generic
   ok  generic card refused, draft unchanged
STEP 14 close
   ok  closing destroys the draft
   ok  sample level state and run random streams untouched
   ok  global random stream untouched
   ok  pre-run BAN scope still empty
REPLAY OK · 14 steps · 0 mismatches
```

## zh · medium

```
STEP 01 start
   ok  default sample, nothing excluded, badge says preview only
   ok  options listed by name, compress protected because refine needs it
STEP 02 pick_a
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 03 again
   ok  second click cancels: default again
STEP 04 pick_a2
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 05 replace_b
   ok  another card replaces the draft (one at most)
STEP 06 restore
   ok  restore default gives the identical set
STEP 07 pick_b
   ok  draft back on god_earth_dig
STEP 08 protected
   ok  compress refused (refine still needs it), draft kept
STEP 09 to_prereq
   ok  prereq sample: god_earth_dig is still an option there, draft kept
STEP 10 refine
   ok  refine is an option once compress is taken
STEP 11 to_all_quals
   ok  all-quals sample: refine is not drawable there, draft dropped (never moved to another card)
STEP 12 old_id
   ok  unknown id refused, draft unchanged
STEP 13 generic
   ok  generic card refused, draft unchanged
STEP 14 close
   ok  closing destroys the draft
   ok  sample level state and run random streams untouched
   ok  global random stream untouched
   ok  pre-run BAN scope still empty
REPLAY OK · 14 steps · 0 mismatches
```

## zh · large

```
STEP 01 start
   ok  default sample, nothing excluded, badge says preview only
   ok  options listed by name, compress protected because refine needs it
STEP 02 pick_a
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 03 again
   ok  second click cancels: default again
STEP 04 pick_a2
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 05 replace_b
   ok  another card replaces the draft (one at most)
STEP 06 restore
   ok  restore default gives the identical set
STEP 07 pick_b
   ok  draft back on god_earth_dig
STEP 08 protected
   ok  compress refused (refine still needs it), draft kept
STEP 09 to_prereq
   ok  prereq sample: god_earth_dig is still an option there, draft kept
STEP 10 refine
   ok  refine is an option once compress is taken
STEP 11 to_all_quals
   ok  all-quals sample: refine is not drawable there, draft dropped (never moved to another card)
STEP 12 old_id
   ok  unknown id refused, draft unchanged
STEP 13 generic
   ok  generic card refused, draft unchanged
STEP 14 close
   ok  closing destroys the draft
   ok  sample level state and run random streams untouched
   ok  global random stream untouched
   ok  pre-run BAN scope still empty
REPLAY OK · 14 steps · 0 mismatches
```

## en · small

```
STEP 01 start
   ok  default sample, nothing excluded, badge says preview only
   ok  options listed by name, compress protected because refine needs it
STEP 02 pick_a
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 03 again
   ok  second click cancels: default again
STEP 04 pick_a2
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 05 replace_b
   ok  another card replaces the draft (one at most)
STEP 06 restore
   ok  restore default gives the identical set
STEP 07 pick_b
   ok  draft back on god_earth_dig
STEP 08 protected
   ok  compress refused (refine still needs it), draft kept
STEP 09 to_prereq
   ok  prereq sample: god_earth_dig is still an option there, draft kept
STEP 10 refine
   ok  refine is an option once compress is taken
STEP 11 to_all_quals
   ok  all-quals sample: refine is not drawable there, draft dropped (never moved to another card)
STEP 12 old_id
   ok  unknown id refused, draft unchanged
STEP 13 generic
   ok  generic card refused, draft unchanged
STEP 14 close
   ok  closing destroys the draft
   ok  sample level state and run random streams untouched
   ok  global random stream untouched
   ok  pre-run BAN scope still empty
REPLAY OK · 14 steps · 0 mismatches
```

## en · medium

```
STEP 01 start
   ok  default sample, nothing excluded, badge says preview only
   ok  options listed by name, compress protected because refine needs it
STEP 02 pick_a
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 03 again
   ok  second click cancels: default again
STEP 04 pick_a2
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 05 replace_b
   ok  another card replaces the draft (one at most)
STEP 06 restore
   ok  restore default gives the identical set
STEP 07 pick_b
   ok  draft back on god_earth_dig
STEP 08 protected
   ok  compress refused (refine still needs it), draft kept
STEP 09 to_prereq
   ok  prereq sample: god_earth_dig is still an option there, draft kept
STEP 10 refine
   ok  refine is an option once compress is taken
STEP 11 to_all_quals
   ok  all-quals sample: refine is not drawable there, draft dropped (never moved to another card)
STEP 12 old_id
   ok  unknown id refused, draft unchanged
STEP 13 generic
   ok  generic card refused, draft unchanged
STEP 14 close
   ok  closing destroys the draft
   ok  sample level state and run random streams untouched
   ok  global random stream untouched
   ok  pre-run BAN scope still empty
REPLAY OK · 14 steps · 0 mismatches
```

## en · large

```
STEP 01 start
   ok  default sample, nothing excluded, badge says preview only
   ok  options listed by name, compress protected because refine needs it
STEP 02 pick_a
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 03 again
   ok  second click cancels: default again
STEP 04 pick_a2
   ok  excluding god_earth_camp removes only that id
   ok  report names the card and its effect
STEP 05 replace_b
   ok  another card replaces the draft (one at most)
STEP 06 restore
   ok  restore default gives the identical set
STEP 07 pick_b
   ok  draft back on god_earth_dig
STEP 08 protected
   ok  compress refused (refine still needs it), draft kept
STEP 09 to_prereq
   ok  prereq sample: god_earth_dig is still an option there, draft kept
STEP 10 refine
   ok  refine is an option once compress is taken
STEP 11 to_all_quals
   ok  all-quals sample: refine is not drawable there, draft dropped (never moved to another card)
STEP 12 old_id
   ok  unknown id refused, draft unchanged
STEP 13 generic
   ok  generic card refused, draft unchanged
STEP 14 close
   ok  closing destroys the draft
   ok  sample level state and run random streams untouched
   ok  global random stream untouched
   ok  pre-run BAN scope still empty
REPLAY OK · 14 steps · 0 mismatches
```

