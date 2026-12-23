# QA-Entrust-Coverage · 未知数字与回看写入

2026-12-17，main `857b79056`。[原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1875) · [探针](evidence/2026-12-17-qa-scout-look/) · [原始输出](evidence/2026-12-17-qa-scout-look/results.txt)

Linux Godot 4.7.1.stable.official.a13da4feb。各版隔离副本和独立 HOME，使用演练内存档，无玩家档。将对应探针去掉 .txt 放入 tests/run，执行 `godot --headless -s res://tests/run_tests.gd -- test_qa75`，MOD-35 过滤词换成 test_qa75look。侦察复用对应脚本缓存，预查导入退出 0。以下均为缺陷复现，跳过与套件自报未覆盖均 0。

## MOD-25 · 退回，限未知字段

[#1852 原版](https://github.com/oZlUche/packsoudc/commit/74ddab5b2b16259a9139a36b54465607ecee232d)与 [#1861 修复版](https://github.com/oZlUche/packsoudc/commit/0693154cab524b032a73b63a74aa0179311ff3fd) 各失败 14/105，退出 1。两者在未知字段上表现相同，问题早于坏值修复。[上轮 mixed、mixed2 失败与 mixed3 对照](2026-12-17-qa-trial-arrival-scout.md)继续保留。

关闭 scout.probe，将同一输入同时放入 future 和 nested[0].v，经 Mod25Run.round_trip 连续读回两轮。两轮均出现以下表现。

| 输入 | 读回 | 影响 |
|---|---|---|
| 42、-7 | 42.0、-7.0 | Variant 类型与序列化文本变化 |
| 42.0、1.25 | 原值原类型 | 通过 |
| 9007199254740993 | 浮点，转回整数不等于原值 | 数值本身也丢失精度 |

每版类型、序列化各失败 6 项，整数数值失败 2 项。当前行走、探头、开场效果、关闭清单与无扩展字段对照相同，按敌记录未变。未发现真实物品归属或玩家存档损坏。

判据来自 [Mod25Config 的未知键原样保留约定](https://github.com/oZlUche/packsoudc/blob/0693154cab524b032a73b63a74aa0179311ff3fd/core/run/mod_25/mod25_config.gd)和 [run_save、坏值测试的两轮序列化对照](https://github.com/oZlUche/packsoudc/blob/0693154cab524b032a73b63a74aa0179311ff3fd/tests/run/test_mod_25_scout.gd)。本局部接口按可回写原类型和值验收。即使只按 JSON 数值判断，大整数也失败。Mod25Run.restore 只对 records 还原整数。建议为未知整数保存可逆的局部类型及十进制信息，兼容无标记旧档，不将 42.0 一律转为整数。未验证未来扩展消费者。

## MOD-35 · 同件同槽跨章仍写入

[#1864 cdad97d32](https://github.com/oZlUche/packsoudc/commit/cdad97d3264264b1066d08dbd821bbe9349b47ae) 失败 12/40，退出 1。接[原复现及测试格式问题](2026-12-17-chaos-risk-soup-tray.md)。持 08P4 查 sw_a 槽 0，Mod35Run 两轮存读，关闭 check，分别开关 search.p4_cut。预览本身未改变记录和动作数。写入调用应返回 check_off，保留已有结果只读显示。

同槽两种开关均返回空原因、记录变化、动作数 2→3，换章后同槽 3→4。另一槽与同名 sw_b 槽 0 正确拒绝。余次和当前风险未变。四个失败场景各违反拒绝、记录、动作数三项。待修复后核随机流、只关风险时的正常预查及百分号格式。此次无新增工具错误或预期负例告警。

本轮未测正式宿主、全量阶段回归、图形、真人与实机。不覆盖 #1838 食堂同步与退出残留。
