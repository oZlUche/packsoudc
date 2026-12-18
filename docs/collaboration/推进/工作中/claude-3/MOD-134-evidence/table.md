## map buffs by source (shell) vs original module

| # | action | result | weakened left | marked left | state | effective | expired | original weakened left |
|---|---|---|---|---|---|---|---|---|
| 1 | grant A weakened | new | 5 | 0 | active | weakened |  | 5 |
| 2 | grant F permanent | new | 5 | -1 | active | weakened, marked |  | 5 |
| 3 | wait | tick | 4 | -1 | active | weakened, marked |  | 4 |
| 4 | grant B weakened | refresh | 5 | -1 | active | weakened, marked |  | 5 |
| 5 | replay A | replay | 5 | -1 | active | weakened, marked |  | 5 |
| 6 | wait | tick | 4 | -1 | active | weakened, marked |  | 4 |
| 7 | pause | true | 4 | -1 | paused |  |  | 4 |
| 8 | wait x2 | no tick | 4 | -1 | paused |  |  | 4 |
| 9 | grant C while paused | refused paused | 4 | -1 | paused |  |  | 4 |
| 10 | resume | true | 4 | -1 | active | weakened, marked |  | 4 |
| 11 | wait x4 | tick x4 | 0 | -1 | active | marked | weakened | 0 |
| 12 | wait | tick | 0 | -1 | active | marked | weakened | 0 |

change events on record 9 (rows 9)
