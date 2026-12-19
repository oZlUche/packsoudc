# MOD-472 证据

基线 30fa61dec，代码 878f462b5。真实配方目录 33 条。

| 命令 | 退出码 | 输出 |
|---|---|---|
| `godot --headless --path . -s res://tools/mod_472_recipe_choice.gd -- --a=linen_bolt --b=bandage` | 0 | `M472 {"diff":{},"host":"bandage_roll","on":true,"own":{"hits":1,"id":"bandage_roll","pos":1,"reason":"picked"},"rows":1,"shadowed":[],"total":33}` |
| `... -- --a=bandage --b=linen_bolt --off` | 0 | `M472 {"host":"bandage_roll","on":false,"rows":0,"total":33}` |
| `... -- --a=bandage --b=bandage` | 0 | `M472 {"diff":{},"host":"","on":true,"own":{"hits":0,"id":"","pos":-1,"reason":"none"},"rows":1,"shadowed":[],"total":33}` |
| `... -- --a=bandage` | 2 | `M472 bad_arg` |
| `tests/run_tests.gd -- tests/run/test_mod_472_recipe_choice.gd` | 0 | 通过 33 项断言 |
