# MOD-495 证据

基线 be986b0e5。自由模式章节真实开局 + 真实 extract_default。命令：`godot --headless --path . -s res://tools/mod_495_entrust_access.gd -- ...`，每例查询前后快照一致。

| 参数 | 退出码 | 撤离 | 托付 | 剩几步 | 余位 | 封存 | 独立账 |
|---|---|---|---|---|---|---|---|
| `--type=extract` | 0 | 是 | 是 | 60 | 9 | 0 | 一致 |
| `--type=extract --fee=30` | 0 | 是 | 否「条件还没满足」 | 60 | 9 | 0 | 一致 |
| `--type=resource` | 0 | 是 | 否「条件还没满足」 | 60 | 9 | 0 | 一致 |
| `--type=random --resolved=extract` | 0 | 是 | 是 | 60 | 9 | 0 | 一致 |
| `--type=extract --close=1` | 0 | 是 | 是 | 60 | 9 | 0 | 一致 |
| `--type=extract --close=1 --step=1` | 0 | 否「这个撤离点已经关闭了」 | 否「条件还没满足」 | 59 | 9 | 0 | 一致 |
| `--type=extract --close=0 --pause=countdown` | 0 | 是 | 是 | -1 | 9 | 0 | 一致 |
| `--type=extract --pause=safe` | 0 | 是 | 否「条件还没满足」 | 60 | 9 | 0 | 一致 |
| `--type=extract --put=9 --seal` | 0 | 是 | 是 | 60 | 0 | 9 | 一致 |
| `--type=extract --off` | 0 | 是 | 是 | 60 | - | 0 | 一致 |
| `--type=extract --put=-1` | 2 | `M495 bad_arg` | | | | | |
| `--bogus` | 2 | `M495 bad_arg` | | | | | |
| `tests/run_tests.gd -- tests/run/test_mod_495_entrust_access.gd` | 0 | 通过 105 项断言 | | | | | |
