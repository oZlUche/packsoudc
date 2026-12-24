# 局内模块独立开关回归

代码 `b9366982d`，Linux，Godot 4.7.1 stable a13da4feb，项目根目录执行。以下两次测试有重叠，不累计。

```sh
godot --headless --script res://tests/run_tests.gd -- run_modules run_hooks crystal_148 characters_256 run_buffs food_eat_458 belt_147 test_erosion test_hunters test_layering
godot --headless --script res://tests/run_tests.gd -- run_modules
```

| 运行 | 证据 | 退出码 |
|---|---|---|
| 相关回归 | 11 套件，2020 项断言通过，跳过 0，76097 ms | 0 |
| 补充全关开局与章节复用后重跑 | 1 套件，152 项断言通过，跳过 0，5379 ms | 0 |

- 玩法验证未见断言失败。种子 1 全关仍能选出生点、编译玩家，存档模块表为空。逐项检查默认清单单开和单关。暂停耐久后结算不扣晶石次数，暂停军功后胜利不加点，恢复后各生效一次。地图增益和进食分别暂停时，对方仍扣一步。腰带 hook 暂停时缺席、恢复后可用。JSON 续玩、旧档、未知键保留、同章节两局隔离通过。
- 预期负向日志来自 test_run_hooks.gd 故意拼错 saef_open。工具方面，初次导入时默认 HOME 不可写，测试使用临时 HOME。退出报告对象和资源未释放，相关回归另报分配器和 RID 残留，来源未定位，未据此判定无泄漏。
- 未跑全量、图形交互、跨平台与全部组合的完整出征结算。未验证其他模块中途停用。没有增加玩家开关界面、弹窗或操作步骤。
