## ground custody over two points (A = 1, B = 2)

| # | step | storing | left (uid where@node) | back (uid from@node) | landing replay | conflicts | occurrences max |
|---|---|---|---|---|---|---|---|
| 1 | drop #2 at A, go B | true | #2 stash@1 | — | 0 | 0 | 1 |
| 2 | go A | true | — | #2 stash@1 | 0 | 0 | 1 |
| 3 | go B (store again) | true | #2 stash@1 | — | 0 | 0 | 1 |
| 4 | pause, drop #3 at B, go A | false | #3 kept@2 | #2 stash@1 | 0 | 0 | 1 |
| 5 | resume, go B | true | #2 stash@1 | #3 kept@2 | 0 | 0 | 1 |
| 6 | take #3 into bag, go A | true | — | #2 stash@1 | 0 | 0 | 1 |

final ledger:

- #2 shortsword ground@1 spot [0.25, 0.5] tilt 0.3
- #1 bag_leather bag@-1 spot [] tilt 0.0
- #3 shortsword bag@-1 spot [] tilt 0.0
