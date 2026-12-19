# P07-T26 `--table` 输出（在 `347904fb7` 上）


原值（Scout.compare two_ways，200 生命，敌 1.2 秒，我 2.4 秒）：普通 削 30% 剩 140 敌 12 我 24；抢先 削 20% 剩 160 敌 12 我 9

| scene | pick | event | t (0.1 s) | side / kind | hit | roll | dodged | foe acted before | wait receipt | wait used after |
|---|---|---|---|---|---|---|---|---|---|---|
| main | plain | a1 | 0 | raid cut 30% → 140 |  |  |  | false |  | false |
| main | plain | f1 | 12 | foe hit |  | 99 | false | false |  | false |
| main | plain | m1 | 24 | me own | true |  |  | true | 4 | true |
| main | plain | m2 | 45 | me own | true |  |  | true | 0 | true |
| main | rush | a1 | 0 | raid cut 20% → 160 |  |  |  | false |  | false |
| main | rush | m1 | 9 | me own | true |  |  | false | 8 | true |
| main | rush | f1 | 12 | foe hit |  | 99 | false | false |  | true |
| main | rush | m2 | 30 | me own | true |  |  | true | 0 | true |
| miss | plain | a1 | 0 | raid cut 30% → 140 |  |  |  | false |  | false |
| miss | plain | f1 | 12 | foe hit |  | 99 | false | false |  | false |
| miss | plain | m1 | 24 | me own | false |  |  | true | 0 | false |
| miss | plain | m2 | 45 | me own | true |  |  | true | 4 | true |
| miss | rush | a1 | 0 | raid cut 20% → 160 |  |  |  | false |  | false |
| miss | rush | m1 | 9 | me own | false |  |  | false | 0 | false |
| miss | rush | f1 | 12 | foe hit |  | 99 | false | false |  | false |
| miss | rush | m2 | 30 | me own | true |  |  | true | 4 | true |
| dodged | plain | a1 | 0 | raid cut 30% → 140 |  |  |  | false |  | false |
| dodged | plain | f1 | 12 | foe hit |  | 0 | true | false |  | false |
| dodged | plain | m1 | 24 | me own | true |  |  | true | 4 | true |
| dodged | plain | m2 | 45 | me own | true |  |  | true | 0 | true |
| dodged | rush | a1 | 0 | raid cut 20% → 160 |  |  |  | false |  | false |
| dodged | rush | m1 | 9 | me own | true |  |  | false | 8 | true |
| dodged | rush | f1 | 12 | foe hit |  | 0 | true | false |  | true |
| dodged | rush | m2 | 30 | me own | true |  |  | true | 0 | true |
| dot | plain | a1 | 0 | raid cut 30% → 140 |  |  |  | false |  | false |
| dot | plain | d1 | 12 | foe dot |  | -1 | false | false |  | false |
| dot | plain | m1 | 24 | me own | true |  |  | false | 8 | true |
| dot | plain | m2 | 45 | me own | true |  |  | false | 0 | true |
| dot | rush | a1 | 0 | raid cut 20% → 160 |  |  |  | false |  | false |
| dot | rush | m1 | 9 | me own | true |  |  | false | 8 | true |
| dot | rush | d1 | 12 | foe dot |  | -1 | false | false |  | true |
| dot | rush | m2 | 30 | me own | true |  |  | false | 0 | true |
| extra | plain | a1 | 0 | raid cut 30% → 140 |  |  |  | false |  | false |
| extra | plain | e1 | 5 | me extra | true |  |  | false | 0 | false |
| extra | plain | f1 | 12 | foe hit |  | 99 | false | false |  | false |
| extra | plain | c1 | 13 | me counter | true |  |  | true | 0 | false |
| extra | plain | m1 | 24 | me own | true |  |  | true | 4 | true |
| extra | plain | m2 | 45 | me own | true |  |  | true | 0 | true |
| extra | rush | a1 | 0 | raid cut 20% → 160 |  |  |  | false |  | false |
| extra | rush | e1 | 5 | me extra | true |  |  | false | 0 | false |
| extra | rush | m1 | 9 | me own | true |  |  | false | 8 | true |
| extra | rush | f1 | 12 | foe hit |  | 99 | false | false |  | true |
| extra | rush | c1 | 13 | me counter | true |  |  | true | 0 | true |
| extra | rush | m2 | 30 | me own | true |  |  | true | 0 | true |
| early | plain | a1 | 0 | raid cut 30% → 140 |  |  |  | false |  | false |
| early | plain | m1 | 10 | me own | true |  |  | false | 8 | true |
| early | plain | f1 | 12 | foe hit |  | 99 | false | false |  | true |
| early | plain | m2 | 31 | me own | true |  |  | true | 0 | true |
| early | rush | a1 | 0 | raid cut 20% → 160 |  |  |  | false |  | false |
| early | rush | m1 | 0 | me own | true |  |  | false | 8 | true |
| early | rush | f1 | 12 | foe hit |  | 99 | false | false |  | true |
| early | rush | m2 | 21 | me own | true |  |  | true | 0 | true |
| tie_foe | plain | a1 | 0 | raid cut 30% → 140 |  |  |  | false |  | false |
| tie_foe | plain | f1 | 12 | foe hit |  | 99 | false | false |  | false |
| tie_foe | plain | m1 | 27 | me own | true |  |  | true | 4 | true |
| tie_foe | plain | m2 | 48 | me own | true |  |  | true | 0 | true |
| tie_foe | rush | a1 | 0 | raid cut 20% → 160 |  |  |  | false |  | false |
| tie_foe | rush | f1 | 12 | foe hit |  | 99 | false | false |  | false |
| tie_foe | rush | m1 | 12 | me own | true |  |  | true | 4 | true |
| tie_foe | rush | m2 | 33 | me own | true |  |  | true | 0 | true |
| tie_me | plain | a1 | 0 | raid cut 30% → 140 |  |  |  | false |  | false |
| tie_me | plain | f1 | 12 | foe hit |  | 99 | false | false |  | false |
| tie_me | plain | m1 | 27 | me own | true |  |  | true | 4 | true |
| tie_me | plain | m2 | 48 | me own | true |  |  | true | 0 | true |
| tie_me | rush | a1 | 0 | raid cut 20% → 160 |  |  |  | false |  | false |
| tie_me | rush | m1 | 12 | me own | true |  |  | false | 8 | true |
| tie_me | rush | f1 | 12 | foe hit |  | 99 | false | false |  | true |
| tie_me | rush | m2 | 33 | me own | true |  |  | true | 0 | true |

各场景结论（全部揭晓后）：
- main · plain：偷袭后 140，首动 我 24 / 敌 12，乘机 [4, 0] 合计 4
- main · rush：偷袭后 160，首动 我 9 / 敌 12，乘机 [8, 0] 合计 8
- miss · plain：偷袭后 140，首动 我 24 / 敌 12，乘机 [4] 合计 4
- miss · rush：偷袭后 160，首动 我 9 / 敌 12，乘机 [4] 合计 4
- dodged · plain：偷袭后 140，首动 我 24 / 敌 12，乘机 [4, 0] 合计 4
- dodged · rush：偷袭后 160，首动 我 9 / 敌 12，乘机 [8, 0] 合计 8
- dot · plain：偷袭后 140，首动 我 24 / 敌 12，乘机 [8, 0] 合计 8
- dot · rush：偷袭后 160，首动 我 9 / 敌 12，乘机 [8, 0] 合计 8
- extra · plain：偷袭后 140，首动 我 24 / 敌 12，乘机 [4, 0] 合计 4
- extra · rush：偷袭后 160，首动 我 9 / 敌 12，乘机 [8, 0] 合计 8
- early · plain：偷袭后 140，首动 我 10 / 敌 12，乘机 [8, 0] 合计 8
- early · rush：偷袭后 160，首动 我 0 / 敌 12，乘机 [8, 0] 合计 8
- tie_foe · plain：偷袭后 140，首动 我 27 / 敌 12，乘机 [4, 0] 合计 4
- tie_foe · rush：偷袭后 160，首动 我 12 / 敌 12，乘机 [4, 0] 合计 4
- tie_me · plain：偷袭后 140，首动 我 27 / 敌 12，乘机 [4, 0] 合计 4
- tie_me · rush：偷袭后 160，首动 我 12 / 敌 12，乘机 [8, 0] 合计 8

原题判定：抢先 → met []；普通 → not_yet ["order", "wait"]；两栏差 { "left": 20, "lead": 15, "wait": 4 }
