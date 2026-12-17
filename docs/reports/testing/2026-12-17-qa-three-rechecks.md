# T16、T21 输入与 T26 首动说明独立复测

2026-12-17 · 检验线 · 对照 main b62bbc861 · [观察输出、截图校验值与同目录脚本](evidence/2026-12-17-qa-three-rechecks/results.txt)

三份修复在各自授权范围内通过。T21 另有界面测试入口仍报错。以下结果只对应分支，未合并候选或作阶段放行。

## QA-Trial-Viewport · T16 测试及回放通过

fix-02 [#1769](https://github.com/oZlUche/packsoudc/pull/1769)，原版 b406dd545，代码 0cc8b5222，头 15e7813cd。测试与工具只增加尺寸恢复和变换检查。对照[原复现](2026-12-17-qa-star-loss.md)，无头三套件 1125 项通过，原测试 12 条和回放 6 条 det == 0 均归零。中文无头、英文图形、中文图形键盘各 21 步零偏差。中文图形两次回车分别落在 point:6、take:1，Esc 在 end，送键前均 1180×740、行列式 1。重开、焦点回归、编号与文件检查通过。

## QA-Trial-Viewport · T21 回放通过，界面测试另需修复

fix-02 [#1775](https://github.com/oZlUche/packsoudc/pull/1775)，基线 [#1760](https://github.com/oZlUche/packsoudc/pull/1760) af38ea282，代码 7e8c36b85，头 46845ea41。以含首次遭遇锁定的新基线核差异，执行代码仅 tools/p07/p07_trial_ledger.gd 增加 19 行。[原回放](2026-12-17-qa-keys-clock.md) 4 条错误归零，中文无头、英文图形、中文图形键盘各 28 步零偏差。首次及重开窗口可逆，确认后焦点从 keep 到 rest，关闭后回入口，用户文件与编号检查通过。

**新增工具问题。** 无头三套件 777 项均通过，退出 0，但未改动的 tests/ui/test_p07_trial_ledger.gd 第 57 行送键仍出现 8 条 det == 0。用 probe.py 在隔离副本复制该套件并增加观察输出。各组均为同一组 687 项，不累计计数。

| 界面测试对照 | 按键前尺寸 | 行列式 | 报错数 |
|---|---|---|---|
| 默认无头 | 1×1 | 0 | 8 |
| 无头观察副本 QA_SIZE=1 | 1180×740 | 1 | 0 |
| 图形默认 | 1180×740 | 1 | 0 |

确认和取消的按下、释放均可触发。尺寸覆盖仅用于诊断。建议单独修复界面测试，保留原断言与按键，退化时按宿主可用尺寸恢复并检查变换。未发现本例正式玩法或保存错误。

## QA-Faithless-Scout · T26 P3 通过

fix-06 [#1776](https://github.com/oZlUche/packsoudc/pull/1776)，原版 0c65ed3bd，代码 f3a78ee36，头 e64440851。按[主线方案 A](../../collaboration/推进/acceptance.md#clock-26)核对。三套件 378 项通过，中文无头、英文图形各 19 步零偏差。无战斗核心变更。

- 原例及普通对照在 1600×1000、1280×1000 限宽 900 下检查中英文大字。持续伤害 1.2 秒仅为预计敌方首动，实际栏未揭晓写未到，全部揭晓写未自主出手。我方实际 2.4 秒，乘机 +8。普通对照敌方实际 1.2 秒，乘机 +4。窄版逐步揭晓、撤销、重发共 106 项通过，原句与实际行均可读。
- 双方同为 1.2 秒的两个样本，中英文均标同刻。我方先输入为 +8，敌方先输入为 +4。两栏差值和第一层提示已标预计。

## 复现与限制

Godot 4.7.1.stable.official.a13da4feb，独立导出、相同资产复用导入缓存、每进程独立 HOME，PACKSDC_TEXT_SIZE=large。图形为 Xvfb 1920×1200、Mesa llvmpipe、gl_compatibility、Dummy 音频。

1. 每支 --headless --import 后执行 --headless -s res://tests/run_tests.gd --，筛选串依次为 /test_p07_trial_star、/test_p07_trial_ledger、/test_p07_trial_initiative，最后一组同时加 /test_qa_t26_actual_first_ui。
2. 用 -s res://tools/p07/p07_trial_名称.gd -- --replay --lang=zh --size=1280x1000 回放，名称依次为 star、ledger、initiative。图形英文改 en。观察脚本去掉 .txt，star.gd、ledger.gd 用同参数送图形中文按键。运行 probe.py 时父目录含 g1775，筛选 test_qa_ledger_window.gd。clock.gd、narrow.gd 的 -- 后传截图目录，tie.gd 无参数。
3. 3 次导入及 17 次定向进程均退出 0，套件失败、跳过、报告未覆盖均为 0，SCRIPT ERROR 为 0。T21 同一变换错误在原入口与观察副本分别复现，另有虚拟显示 VSync 提示。未跑全量、其他字号、真人或实机。原始日志与图形证据保留于工作区 /workspace/qa-1778.zip。
