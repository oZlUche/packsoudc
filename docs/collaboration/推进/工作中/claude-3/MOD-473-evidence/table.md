# MOD-473 证据

基线 30fa61dec，代码 d8481e00c。真实道具库 892 条。

| 命令 | 退出码 | 输出 |
|---|---|---|
| `godot --headless --path . -s res://tools/mod_473_variant_family.gd -- --id=mage_staff_sun` | 0 | `M473 {"diff":{},"host":["mage_staff","mage_staff_brute","mage_staff_sun"],"not_in_ids":["mage_staff_brute","mage_staff_sun"],"on":true,"root":"mage_staff","root_state":"registered","total":892}` |
| `... -- --id=mage_staff_sun --off` | 0 | `M473 {"host":["mage_staff","mage_staff_brute","mage_staff_sun"],"on":false,"total":892}` |
| `... -- --id=m473_none` | 0 | `M473 {"diff":{},"host":[],"not_in_ids":[],"on":true,"root":"m473_none","root_state":"empty","total":892}` |
| `...`（无参数） | 2 | `M473 bad_arg` |
| `tests/run_tests.gd -- tests/run/test_mod_473_variant_family.gd` | 0 | 通过 35 项断言 |
