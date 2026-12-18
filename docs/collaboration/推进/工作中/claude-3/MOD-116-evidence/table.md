## hand-in `legion_check_materials` (uids [1,2,3,4,5])

| case | ok | why | take | skip | entry after | got | funds |
|---|---|---|---|---|---|---|---|
| duplicate uid (quote) | - | dup_uid | - | - | ["taken",0,0] | - | 1000 |
| step 1: one piece | true | - | `[1]` | `{}` | ["taken",0,1] | `{}` | 1000 |
| same req again | true | replay | `[1]` | `{}` | ["taken",0,1] | `{}` | 1000 |
| commissions off | false | off | `[]` | `{}` | ["taken",0,1] | `{}` | 1000 |
| write failed | false | write | `[]` | `{}` | ["taken",0,1] | `{}` | 1000 |
| last step: closes | true | - | `[2,3]` | `{"4":"over_need","5":"over_need"}` | ["done",0,0] | `{"faction":"legion","funds":0.0,"items":0.0,"opens":"","rep":5.0}` | 1000 |
| after close (quote) | - | not_taken | - | - | ["done",0,0] | - | 1000 |

## camp report `cartographers_redraw`

| field | value |
|---|---|
| quote why | - |
| goal | camp_report |
| ok / why | true / - |
| state after | done |
| grants | `["bias"]` |
