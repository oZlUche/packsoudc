
# MOD-370 残缺档案并列

文件 24 个，读前读后字节相同：true；原 stems 13 个，按名升序 true；list 5 场，新的在前 true。

不认识的文件：20261219-000013_x.replay.json.tmp, 20261219-000014_x.json, readme.md

| 主干 | 有哪几份 | 回放（独立判定） | 日志 | 原 stems | 原 list（位置） | 还原 | 事件 | 胜方 | 时长 | 列不出原因 | 与日志头一致 | 像正常空战斗 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| full | trace+text+replay | ok | ok（1256 条，坏 0） | 是 | 是（4） | 是 | 622 | 0 | 316000 |  | 是 |  |
| logonly | trace+text | missing | ok（1255 条，坏 0） | 是 | 否 | 否 | -1 | <null> | <null> | no_replay | 否 |  |
| replayonly | replay | ok | missing（0 条，坏 0） | 是 | 是（3） | 是 | 622 | 0 | 316000 |  | 否 |  |
| emptyreplay | trace+text+replay | empty | ok（1255 条，坏 0） | 是 | 否 | 否 | -1 | <null> | <null> | replay_empty | 否 |  |
| cut | trace+replay | bad_json | ok（1256 条，坏 0） | 是 | 否 | 否 | -1 | <null> | <null> | replay_bad_json | 否 |  |
| v2 | replay | bad_version | missing（0 条，坏 0） | 是 | 否 | 否 | -1 | <null> | <null> | replay_bad_version | 否 |  |
| noresult | replay | no_result | missing（0 条，坏 0） | 是 | 否 | 否 | -1 | <null> | <null> | replay_no_result | 否 |  |
| emptyresult | replay | result_empty | missing（0 条，坏 0） | 是 | 是（2） | 是 | 0 | -1 | 0 | replay_result_empty | 否 | **是** |
| resultlist | replay | result_not_object | missing（0 条，坏 0） | 是 | 否 | 否 | -1 | <null> | <null> | replay_result_not_object | 否 |  |
| emptytrace | trace+replay | ok | empty（0 条，坏 0） | 是 | 是（1） | 是 | 622 | 0 | 316000 |  | 否 |  |
| textonly | text | missing | missing（0 条，坏 0） | 是 | 否 | 否 | -1 | <null> | <null> | no_replay | 否 |  |
| badline | trace+replay | ok | bad_lines（1255 条，坏 1） | 是 | 是（0） | 是 | 622 | 0 | 316000 |  | 否 |  |
| plainresult | replay | plain_json | missing（0 条，坏 0） | 是 | 否 | 否 | -1 | <null> | <null> | replay_plain_json | 否 |  |
