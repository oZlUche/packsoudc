| 样本 | 可还原 | 原因 | 回放场数 | 统计场数 | 逐场 |
|---|---|---|---|---|---|
| 真实一局 | true |  | 1 | 1 | 1:ok |
| 同点两战（按序号） | true |  | 2 | 2 | 1:ok 2:ok |
| 同点两战（按点找） | false | ambiguous | — | — | 候选 2 份 |
| 统计少一场 | false | count_mismatch | 3 | 2 | 1:ok 2:ok 3:no_stats |
| 第一场残缺 | false | count_mismatch | 3 | 2 | 1:bad_json 2:ok 3:no_stats |
| 旧局已清 | false | no_replays | 0 | 0 |  |
