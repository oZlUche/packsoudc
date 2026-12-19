# MOD-480 证据

基线 be986b0e5。台架：RingMapConfig.sample(5) 种子 3，出生点第一个邻点。

| 命令 | 退出码 | 结果 |
|---|---|---|
| `godot --headless --path . -s res://tools/mod_480_event_ranges.gd -- --kind=steps --min=5 --max=8 --steps=8` | 0 | 可选；副本 choose 8 → 10，事件了结；宿主与独立账一致 |
| `... --kind=steps --min=5 --max=8 --steps=9` | 0 | 锁住「需要步数 5～8」；副本 choose 返回假，步数仍 9，事件仍挂 |
| `... --kind=bracket --min=0` | 0 | 没接段位：段位 -1，锁住「需要段位 ≥ 0」 |
| `... --kind=depth --min=0 --band=3 --eroded=3 --off` | 0 | 首层深度 0 可选；明细关，独立账为空 |
| `... --kind=x` | 2 | `M480 bad_arg` |
| `tests/run_tests.gd -- tests/run/test_mod_480_event_ranges.gd` | 0 | 通过 64 项断言 |
