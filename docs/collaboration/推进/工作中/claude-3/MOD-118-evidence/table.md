## extract scenes (free_mode seed 7)

| case | node | fee | closes at | quote | ok | why | wallet after | spent | ends |
|---|---|---|---|---|---|---|---|---|---|
| paid, exact coins | 35 | 50 | -1 | - | true | - | 0 | `[[-50,"extract"]]` | 1 |
| paid, one short | 35 | 50 | -1 | short | false | short | 49 | `[]` | 0 |
| free | 22 | 0 | 30 | - | true | - | 0 | `[]` | 1 |
| free, closes after quote | 22 | 0 | 30 | - | false | closed | 0 | `[]` | 0 |
| free, countdown off | 22 | 0 | -1 | - | true | - | 0 | `[]` | 1 |
| paid point, paid extract off | 35 | 0 | -1 | - | true | - | 0 | `[]` | 1 |
| closing point, paid extract off | 22 | 0 | 30 | closed | false | closed | 0 | `[]` | 0 |
