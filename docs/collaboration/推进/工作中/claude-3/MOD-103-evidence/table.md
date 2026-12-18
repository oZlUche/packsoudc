## levels

`{"board_cols":1,"board_rows":1,"market":1,"pack":2,"safe_box":2,"staffcraft":2,"warehouse":2}`

## matrix

| case | levels kept | buffs | safe | board | pages | market | staffcraft recipe lv | stamp |
|---|---|---|---|---|---|---|---|---|
| all_on | true | 1 | (2, 2) | (1, 1) | 3 | 2 | 2 | `dceab37a` |
| research_off | true | 1 | (2, 2) | (1, 1) | 3 | 2 | 2 | `dceab37a` |
| effects_off | true | 0 | (0, 0) | (0, 0) | 1 | 1 | 0 | `ac1835eb` |
| one_off | true | 1 | (2, 2) | (0, 1) | 3 | 2 | 2 | `7b6be171` |
| two_off | true | 0 | (2, 2) | (1, 1) | 3 | 1 | 2 | `d7549c51` |
| research_and_one | true | 1 | (0, 0) | (1, 1) | 3 | 2 | 2 | `66405290` |
| research_and_effects | true | 0 | (0, 0) | (0, 0) | 1 | 1 | 0 | `ac1835eb` |

## read during derive (effects off, safe_box real level 2)

| host | level seen |
|---|---|
| Mod103 copy | [2] |
| Mod05CampHost.derive_effects (old) | [0] |
