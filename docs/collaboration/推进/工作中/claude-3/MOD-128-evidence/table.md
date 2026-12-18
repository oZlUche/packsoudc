## erosion receipts (shell) vs original field

| # | action | clock | bands | crossed | next at | warned | node | entered | depth | vitality | items eroded | replay | same as original |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | wait 12 | 12 | -1 | 0 | 18 | -1 | 3 | false | -1 | 0 | — | 0 | true |
| 2 | wait 6 | 18 | 0 | 1 | 30 | -1 | 3 | false | 0 | 1 | — | 0 | true |
| 3 | step | 19 | 0 | 0 | 30 | -1 | 2 | true | 0 | 1 | — | 0 | true |
| 4 | wait 10 | 29 | 0 | 0 | 30 | 1 | 2 | false | 0 | 1 | — | 0 | true |
| 5 | jump to 41 + step | 42 | 2 | 2 | 54 | 1 | 1 | true | 2 | 3 | shortsword 0→1 | 0 | true |
| 6 | wait 1 | 43 | 2 | 0 | 54 | 1 | 1 | false | 2 | 3 | — | 0 | true |
| 7 | step back | 44 | 2 | 0 | 54 | 1 | 2 | true | 2 | 3 | shortsword 1→2 | 0 | true |
| 8 | replay settle | 44 | 2 | 0 | 54 | 1 | 2 | true | 2 | 3 | shortsword 1→2 | 1 | true |
| 9 | wait 1 | 45 | 2 | 0 | 54 | 1 | 2 | false | 2 | 3 | — | 0 | true |

vitality shell 24 / original 24; erosion rng shell 7 / original 7; warnings on record 1
