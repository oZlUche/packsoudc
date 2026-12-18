## hunter turns with the shell (each step notified twice) vs original (also notified twice)

| # | action | seq | player | hunter (shell) | dist | senses | born | moved | rng +n | dups | hunter (original) | original rng |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | step | `1/2/2` | 2 | 8 | 7.0 | false | 1 | [0] | 2 | 1 | 9 | 4 |
| 2 | step | `2/3/1` | 1 | 9 | 5.0 | false | 0 | [1] | 2 | 2 | 20 | 7 |
| 3 | step | `3/4/2` | 2 | 9 | 6.0 | false | 0 | [0] | 1 | 3 | 20 | 11 |
| 4 | wait 1 | `4/4/2` | 2 | 20 | 5.0 | false | 0 | [1] | 2 | 4 | 21 | 14 |
| 5 | step | `5/5/1` | 1 | 21 | 3.0 | true | 0 | [1] | 2 | 5 | 10 | 14 |
| 6 | step | `6/6/2` | 2 | 20 | 5.0 | false | 0 | [1] | 2 | 6 | 10 | 14 |
| 7 | step | `7/7/1` | 1 | 20 | 4.0 | false | 0 | [0] | 1 | 7 | 10 | 14 |
| 8 | wait 1 | `8/7/1` | 1 | 21 | 3.0 | true | 0 | [1] | 2 | 8 | 10 | 14 |
| 9 | step | `9/8/2` | 2 | 30 | 4.0 | false | 0 | [1] | 2 | 9 | 10 | 14 |
| 10 | step | `10/9/1` | 1 | 31 | 2.0 | true | 0 | [1] | 0 | 10 | 10 | 14 |
| 11 | step | `11/10/2` | 2 | 31 | 3.0 | true | 0 | [0] | 0 | 11 | 10 | 14 |
| 12 | wait 1 | `12/10/2` | 2 | 31 | 3.0 | true | 0 | [0] | 0 | 12 | 10 | 14 |

shell rng index 16, original rng index 14; encounters on record 0
