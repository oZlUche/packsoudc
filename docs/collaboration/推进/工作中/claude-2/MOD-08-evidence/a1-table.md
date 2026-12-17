## keys / write points (for MOD-10)

| key | write point | owner | compile layers |
|---|---|---|---|
| items.extra_bags | RunState search_opened: SearchSession.extra_ids = ItemAffixes.search_bags() | search extra_ids |  |
| items.affix_new | RunState._stamp_new -> ItemAffixes.stamp | inst.state.affixes (new only) |  |
| items.affix_effects | BattleCompiler 3b: BuildLayers.apply_affixes | (compile only) | affixes |
| items.solo_bags | BattleCompiler 3b: BuildLayers.apply_solo_bags (+ tooltip / layout trial) | (compile only) | solo_bags |
| items.affix_lock | AffixRefresh.submit (P05 360af4397): data[LOCK_KEY] = slot on first paid refresh (MOD-11 / MOD-13) | affixes.lock (P05 processing slot); inst.state.process_hold |  |
| items.sets | RunState.compile_player: tracker.combat_mods / combat_rules | (compile only) | set_mods, set_rules |
| items.growth | GrowthModule._on_advanced / _sync (on_leave reset) | inst.state.growth_ticks/growth_stage/growth_bonus (steps) |  |
| items.honor | HonorModule._on_battle_finished | inst.state.honor/growth_stage (honor) |  |
| items.growth_effects | BattleCompiler 4b' + GridInventory.growth_locks | (compile only) + board growth_locks | growth_stage, growth_locks |
| items.wear | WearModule._on_battle_finished (spend_charge, shatter) | inst.state.charges; shatter |  |

legacy modules: { "growth": "items.growth", "honor": "items.honor", "wear": "items.wear" }; build_sample=false -> ["items.extra_bags", "items.affix_new"]

## cases (uid 1 steps growth, 2 honor plate, 3 fed crystal)

| case | extra bags | resume rng | stamp | layers off | steps grow | honor | wear | first paid lock |
|---|---|---|---|---|---|---|---|---|
| default | true | true | true |  | { 1: 1 } | { 2: 3 } | { 3: 1 } | true |
| items.extra_bags off | false | true | true |  | { 1: 1 } | { 2: 3 } | { 3: 1 } | true |
| items.affix_new off | true | true | false |  | { 1: 1 } | { 2: 3 } | { 3: 1 } | true |
| items.affix_effects off | true | true | true | affixes | { 1: 1 } | { 2: 3 } | { 3: 1 } | true |
| items.solo_bags off | true | true | true | solo_bags | { 1: 1 } | { 2: 3 } | { 3: 1 } | true |
| items.affix_lock off | true | true | true |  | { 1: 1 } | { 2: 3 } | { 3: 1 } | false |
| items.sets off | true | true | true | set_mods,set_rules | { 1: 1 } | { 2: 3 } | { 3: 1 } | true |
| items.growth off | true | true | true |  | {  } | { 2: 3 } | { 3: 1 } | true |
| items.honor off | true | true | true |  | { 1: 1 } | {  } | { 3: 1 } | true |
| items.growth_effects off | true | true | true | growth_stage,growth_locks | { 1: 1 } | { 2: 3 } | { 3: 1 } | true |
| items.wear off | true | true | true |  | { 1: 1 } | { 2: 3 } | {  } | true |
