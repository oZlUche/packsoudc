# T21 界面、T27 无头送键与托付续档

检验线基于 main `71e47e258`。Linux Godot `4.7.1.stable.official.a13da4feb`，每个版本单独导出，每次运行独立 HOME，三次无头导入均退出 0。图形用 Xvfb、OpenGL 兼容模式、大字号，驱动提示不支持切换 V-Sync。[日志摘录](evidence/2026-12-17-qa-input-safe/results.txt)含失败记录。以下套件跳过和框架未覆盖均为 0，重复观察不累加。

## QA-Trial-Viewport

| 候选 | 原套件无头 / 图形 | 观察副本无头 / 图形 | 结论 |
|---|---|---|---|
| [#1786](https://github.com/oZlUche/packsoudc/pull/1786) 49fadb25d → 8c2a5b91f，头 2d8b9a487 | 各 751 项 | 界面各 691 项，8 次送键均 1180×740，行列式 1 | T21 界面独立通过，待合回 |
| [#1779](https://github.com/oZlUche/packsoudc/pull/1779) 082429b9e，头 64db5635b | 各 919 项，无头 8 条 det == 0，图形 0 条 | 界面各 883 项，无头 8 次均 1×1，行列式 0，图形均 1180×740，行列式 1 | T27 无头工具待修 |

以上退出均为 0。按版本分别用 ledger、casework 替换下方 NAME，精确匹配同名 run 与 ui 文件，不含另名 A2。与[上一轮](2026-12-17-qa-three-rechecks.md)宽筛选计数不可直接相减。#1786 仅在原界面脚本加尺寸处理与断言，回放未变。

```sh
godot --headless -s res://tests/run_tests.gd -- /test_p07_trial_NAME.gd
godot --rendering-method gl_compatibility --audio-driver Dummy -s res://tests/run_tests.gd -- /test_p07_trial_NAME.gd
```

[观察脚本](evidence/2026-12-17-qa-input-safe/probes.py.txt)在 g1786、g1779 副本外运行，生成记录送键尺寸的测试副本，筛选 test_qa_input_。T27 另用 --headless -s 生成的 trace.gd 加 -- --replay --lang=zh，27 步全匹配仍有 4 条错误。原界面第 58 行和回放第 193 行均应无变换错误。对照只在每次打印前给对应窗口 w 或 _w 设置 size = Vector2i(1180,740)，不改事件。883 项及 27 步分别退出 0，错误清零。仅定位原因，尚无修复验收结论。

## 主线托付与模块暂停

将[定向脚本](evidence/2026-12-17-qa-input-safe/sealed.gd.txt)复制至隔离项目 tests/run/test_qa_safe_roundtrip.gd，用上述无头命令筛选 test_qa_safe_roundtrip。种子 1，首落点放小包和纱布，转入托付并确认，暂停军功，每轮尝试停用保险箱后做 JSON 序列化、释放和恢复，首轮读档后恢复军功。三次均拒绝卸下容器，UID 2 在背包 0 件、保险箱 1 件，逐件封存，空格可用，不能重复提交，军功依次暂停、启用、启用。15 项通过，退出 0。

两次工具误判均退出 1。[首版](evidence/2026-12-17-qa-input-safe/safe.gd.txt)未准备物品，5/13 失败。[补入物品后](evidence/2026-12-17-qa-input-safe/fixture.gd.txt)仍按旧整箱锁判断，3/15 失败。依据 core/run/modules/safe_module.gd 第 287 号规则改查 is_sealed(uid)，保留所有权检查。无新增游戏缺陷。未测完整撤离入库、磁盘断写、其他模块组合、真人和实机。

## 巡查边界

#1769、#1775、#1776 与合回头 06dc8191c、49fadb25d、adfd8d507 文件树分别一致。T17 #1777 退出残留仍按 QA-Earth-Preview 跟踪。#1601 仍为 360af4397，无新最终候选，未跑全量或做阶段放行。
