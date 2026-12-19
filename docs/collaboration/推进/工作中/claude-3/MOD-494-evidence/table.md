# MOD-494 证据

基线 be986b0e5。真实科技 market / smithy 各 2 级。命令：`godot --headless --path . -s res://tools/mod_494_facility_threshold.gd -- ...`

| 参数 | 退出码 | 可选 | 问的铺子级 | 集市 / 铁匠铺 | 派生表 |
|---|---|---|---|---|---|
| `--facility=market --level=2 --market=1` | 0 | 是 | 2 | 2 / 1 | {market: 2} |
| `--facility=smithy --level=2 --market=2` | 0 | 否「条件还没满足」 | 1 | 3 / 1 | {market: 3} |
| `--facility= --level=1` | 0 | 是（空编号按 1 级） | 1 | 1 / 1 | {} |
| `--facility=market --level=1 --no-meta --off` | 0 | 否 | 无局外 | - | 独立账空 |
| `--facility=market --level=x` | 2 | `M494 bad_arg` | | | |
| `tests/run_tests.gd -- tests/run/test_mod_494_facility_threshold.gd` | 0 | 通过 42 项断言 | | | |
