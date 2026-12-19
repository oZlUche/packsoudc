# MOD-471 证据

基线 30fa61dec，代码 fd1a329a2。

| 命令 | 退出码 | 输出 |
|---|---|---|
| `godot --headless --path . -s res://tools/mod_471_staff_roundtrip.gd -- --runs=49` | 0 | `M471 {"diff":{},"host":[[50,true],[0,false],[0,false]],"on":true,"rows":3}` |
| `... -- --runs=49 --off` | 0 | `M471 {"diff":{},"host":[[50,true],[0,false],[0,false]],"on":false,"rows":0}` |
| `... -- --runs=48` | 0 | `M471 {"diff":{},"host":[[49,false],[0,false],[0,false]],"on":true,"rows":3}` |
| `... -- --runs=x` | 2 | `M471 bad_arg --runs=x` |
| `tests/run_tests.gd -- tests/run/test_mod_471_staff_roundtrip.gd` | 0 | 通过 37 项断言 |

旧档对照（run_old_saves）：

| uid | 定义 | 旧状态 | 分类 | 宿主回营后 | 独立账 |
|---|---|---|---|---|---|
| 4711 | mage_staff | {} | 缺键 / 缺键 | 0 | 0 |
| 4712 | mage_staff | runs -3 | 负数 / 缺键 | 0（原值 -3.0 保留） | 0 |
| 4713 | mage_staff | run_in false, runs 5 | 浮点 / 显式假值 | 6 | 5 |
| 4714 | club | run_in true | 缺键 / 真 | 1 | 0 |
