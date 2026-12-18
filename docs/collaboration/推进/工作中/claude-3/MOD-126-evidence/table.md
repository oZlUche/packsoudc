## preview vs started run (budget 500, every 50 over = 1 step)

| case | real | effective | over | penalty | preview limit | run limit | closes at (preview / run) | match |
|---|---|---|---|---|---|---|---|---|
| exact | 500 | 500 | 0 | 0 | 60 | 60 | 30 / 30 | yes |
| 49 over | 549 | 549 | 49 | 0 | 60 | 60 | 30 / 30 | yes |
| one step over | 550 | 550 | 50 | 1 | 59 | 59 | 29 / 29 | yes |
| far over | 900 | 900 | 400 | 8 | 52 | 52 | 26 / 26 | yes |
| budget off | 900 | 0 | 0 | 0 | 60 | 60 | 30 / 30 | yes |
| countdown off | 900 | 0 | 0 | 0 | 0 | 0 | -1 / -1 | yes |

## ledger (no carry, limit 60, closes at 30)

| step | reason | clock | spent | left | closed | crossed | phase |
|---|---|---|---|---|---|---|---|
| 1 | step | 1 | 1 | 59 | false | false | 1 |
| 2 | wait | 3 | 3 | 57 | false | false | 1 |
| 3 | wait | 28 | 28 | 32 | false | false | 1 |
| 4 | wait | 32 | 32 | 28 | true | true | 1 |
| 5 | wait | 72 | 72 | 0 | true | false | 2 |
| 6 | wait | 77 | 77 | 0 | true | false | 2 |

- notices: 0; ends: `[[2,"time_out"]]`
