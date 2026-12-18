## camp meal fullness by arrival

| # | action | node | first | satiety | state | carry bonus | regen axis | warns | ends |
|---|---|---|---|---|---|---|---|---|---|
| 1 | spawn | 1 | — | 5 | fed | +1 | 5 | 0 | 0 |
| 2 | wait 2 | 1 | false | 5 | fed | +1 | 5 | 0 | 0 |
| 3 | new | 2 | true | 4 | fed | +1 | 5 | 0 | 0 |
| 4 | new | 3 | true | 3 | fed | +1 | 5 | 0 | 0 |
| 5 | new | 4 | true | 2 | fed | +1 | 5 | 0 | 0 |
| 6 | back | 3 | false | 2 | fed | +1 | 5 | 0 | 0 |
| 7 | new | 15 | true | 1 | fed | +1 | 5 | 1 | 0 |
| 8 | new | 14 | true | 0 | grace | +1 | 0 | 1 | 1 |
| 9 | back | 15 | false | 0 | grace | +1 | 0 | 1 | 1 |
| 10 | new | 16 | true | 0 | hungry | +0 | 0 | 1 | 1 |
| 11 | new | 5 | true | 0 | hungry | +0 | 0 | 1 | 1 |

spent 5 of 5; duplicate arrivals 0
