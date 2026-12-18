| case | ok | why | departs | revokes | pot left | effect count | ops |
|---|---|---|---|---|---|---|---|
| meal ok | true | - | 1 | 0 | 0 | 2 | record_eaten,clear_pot |
| cell moved after quote | false | stale | 0 | 0 | 1 | 0 |  |
| eat off after quote | false | stale | 0 | 0 | 2 | 0 |  |
| pot changed during depart | false | stale | 1 | 1 | 3 | 0 |  |
| receiver not ready | false | receiver | 0 | 0 | 2 | 0 |  |
| depart failed | false | failed | 1 | 0 | 2 | 0 |  |
| other trip receipt | false | trip | 1 | 1 | 2 | 0 |  |
| write failed | false | write | 1 | 1 | 2 | 0 |  |
| other save | false | save | 0 | 0 | 2 | 0 |  |
| hungry | true | - | 1 | 0 | 2 | 0 | clear_last |
