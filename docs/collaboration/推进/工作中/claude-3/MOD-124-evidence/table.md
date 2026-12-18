## claims (fixed: every 10, 30 coins + 2 iron_ore; legion: every 25, tag gift)

| case | ok | why | n | seed | funds | got | stored | pending |
|---|---|---|---|---|---|---|---|---|
| fixed #1 | true | - | 1 | 192563587399414102 | 30 | `{"iron_ore":2.0}` | 2 | [] |
| same req again | true | replay | 1 | 192563587399414102 | 30 | `{"iron_ore":2.0}` | 2 | [] |
| fixed #2 | true | - | 2 | 1016816425800099681 | 30 | `{"iron_ore":2.0}` | 2 | [] |
| fixed #3 (none due) | false | none_due | - | - | - | `{}` | 0 | [] |
| legion #1 write failed | false | write | - | - | - | `{}` | 0 | [] |
| legion #1 write unknown | false | unknown | 1 | 458516722272893830 | 0 | `{"hardwood_plank":2.0,"nail_keg":1.0,"steel_ingot":2.0}` | 5 | [] |
| legion while pending | false | pending | - | - | - | `{}` | 0 | [] |
| recover (read back claimed) | - | written | 1 | 458516722272893830 | - | - | - | - |
| legion #1 replay | true | replay | 1 | 458516722272893830 | 0 | `{"hardwood_plank":2.0,"nail_keg":1.0,"steel_ingot":2.0}` | 5 | [] |
| pantheon | false | none_due | - | - | - | `{}` | 0 | [] |
