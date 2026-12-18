## receipt (commissions off, old done one in hand)

| field | value |
|---|---|
| inst | cartographers_redraw#1 |
| got | `{"faction":"cartographers","funds":0.0,"items":0.0,"opens":"bias","rep":10.0}` |
| funds | 0 |
| items | `{}` |
| board before | `{"note":{},"pins":["note_1","note_2","note_3","note_4","",""],"receipts":1,"state":"ready","taken":[],"times":0}` |
| board after | `{"note":{},"pins":["note_1","note_2","note_3","note_4","",""],"receipts":2,"state":"done","taken":[],"times":1}` |

## requests

| case | ok | why | funds after |
|---|---|---|---|
| same req, same inst | true | replay | 1000 |
| same req, other commission | false | req_clash | 1000 |
| other req, same inst | false | claimed | 1000 |
| other save | false | save | 1000 |
| write failed | false | write | 1000 |
| retry after write fail | true | - | 1000 |
