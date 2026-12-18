## previews (menu `a`, uids [1,2,3]; wheat 4 sits in the pot)

| case | why | keep | back | take | gaps | pot after |
|---|---|---|---|---|---|---|
| menu 0 | - | `[]` | `[4]` | `[1,2,3]` | `[]` | 3 |
| cook off | off | `[]` | `[]` | `[]` | `[]` | 0 |
| menu 5 | no_menu | `[]` | `[]` | `[]` | `[]` | 0 |

## applies

| case | ok | why | pot items | store items |
|---|---|---|---|---|
| write failed | false | write | 1 | 3 |
| apply | true | - | 3 | 1 |
| same req again | true | replay | 3 | 1 |
| other save | false | save | 3 | 1 |
| after eat | false | eaten | 3 | 1 |
