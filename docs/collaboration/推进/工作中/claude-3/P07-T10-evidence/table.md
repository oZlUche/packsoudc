# P07-T10 表格（`--table`，取自 3ef5317bf；可测 SHA 793e6bf30 只改参数名）

| sample | acts | fee | extra | left | judged | again | found | hits | verdict | gaps |
|---|---|---:|---:|---:|---:|---:|---|---:|---|---|
| late | [4, "pass", 5, 6] | 3 | 0 | 2 | 1 | 0 |  | 0 | not_yet | not_found |
| late | ["arm", 4, 5, 6] | 3 | 1 | 1 | 1 | 0 | clay_pot | 1 | met |  |
| late | [4, "again", 5, 6] | 3 | 1 | 1 | 1 | 1 |  | 0 | not_yet | not_found |
| wait | [4, "again", 5, 6] | 3 | 1 | 1 | 1 | 1 | clay_bowls | 1 | met |  |
| wait | ["arm", 4, "again", 5, 6] | 3 | 2 | 0 | 1 | 1 | clay_bowls | 1 | not_yet | over |
| wait | ["arm", 4, "pass", 5, 6] | 3 | 1 | 1 | 1 | 0 |  | 0 | not_yet | not_found |
| dry | ["arm", 4, "again", 5, 6] | 3 | 2 | 0 | 1 | 1 |  | 0 | not_yet | not_found, over |
| dry | [4, "pass", 5, 6] | 3 | 0 | 2 | 1 | 0 |  | 0 | not_yet | not_found |
| lucky | [4, 5, 6] | 3 | 0 | 2 | 1 | 0 | bandage, pine_resin | 1 | met |  |
| lucky | ["arm", 4, 5, 6] | 3 | 1 | 1 | 1 | 0 | bandage, pine_resin | 1 | met |  |
| lucky | ["walk:5", "on", 6] | 3 | 0 | 2 | 1 | 0 | bandage, pine_resin | 1 | met |  |
| third | [4, 5, 6] | 3 | 0 | 2 | 1 | 0 | bandage, pine_resin | 3 | met |  |
| full | [4, 5, 6] | 3 | 0 | 2 | 0 | 0 |  | 3 | not_yet | no_chance |
| empty | ["arm", 4, 5, 6] | 3 | 1 | 1 | 1 | 0 |  | 0 | not_yet | not_found |
| tight | [4, "pass", 5, 6] | 3 | 0 | 0 | 1 | 0 |  | 0 | not_yet | not_found |
| late | [9, 5, 4, "pass", 5, 6] | 3 | 2 | 0 | 2 | 0 | iron_ore | 1 | not_yet | over |

## 返程点的两次本地判定（`--seeds`；演练里不显示）

| sample | seed | first roll | second roll |
|---|---:|---:|---:|
| late | 0 | 0.403 | 0.566 |
| wait | 14 | 0.577 | 0.151 |
| dry | 5 | 0.904 | 0.617 |
| lucky | 1 | 0.193 | 0.587 |
| third | 1 | 0.193 | 0.587 |
| full | 1 | 0.193 | 0.587 |
| empty | 1 | 0.193 | 0.587 |
| tight | 0 | 0.403 | 0.566 |
