# T12 修复复测、T21 无头输入与 T26 首动说明

2026-12-17 · 检验线 · main 03cef17a4 · [日志摘要、截图校验值和同目录观察脚本](evidence/2026-12-17-qa-keys-clock/results.txt)

## QA-Trial-Viewport · T12 分支通过

fix-02 [#1766](https://github.com/oZlUche/packsoudc/pull/1766) 认领 a0e9e110d，代码 8b668dd5a，头 12b7b9e11。相对 [#1734](https://github.com/oZlUche/packsoudc/pull/1734) fd131cfd2 仅测试与工具分别增加 20、19 行及交件资料。原断言、输入路径保留。未改游戏。

- 无头运行 -s res://tests/run_tests.gd -- /test_p07_trial_honor，3 套件 1165 项通过，失败、跳过、套件报未覆盖均为 0。原 19 条 det == 0 归零。
- 无头中文、图形英文运行 -s res://tools/p07/p07_trial_honor.gd -- --replay --size=1280x1000，分别加 --lang=zh 和 --lang=en，英文另加 --shot=目录。各 25 步零偏差，原无头 8 条错误归零。核英文第 3 帧指向 (0,2)，共留存 24 帧。
- 图形中文用 physical.gd 替换回放入口送入方向键、Tab、Esc 按下和释放，沿用回放判定。八次送键前窗体 1180×740、行列式 1，25 步零偏差，物品编号、随机流和用户文件检查通过。只关闭 T12 分支复测，待合回目标。

## QA-Trial-Viewport · T21 工具需单独修复

[#1760](https://github.com/oZlUche/packsoudc/pull/1760) 373d10c7e，工具 9cbf3871e。ledger.gd 继承原回放，中文大号，参数 --replay --lang=zh --size=1280x1000。每组 28 步零偏差，确认前焦点 keep，确认后 rest，重新开窗取消后回到入口。

| 条件 | 送键时尺寸 | 行列式 | det == 0 |
|---|---|---|---|
| 默认无头 | 1×1 | 0 | 4 |
| 无头观察脚本 QA_SIZE=1，开窗后设设计尺寸 | 1180×740 | 1 | 0 |
| 图形默认 | 1180×740 | 1 | 0 |

确认与取消按下、释放各报一次。退出 0 和步骤匹配不能排除工具错误。仅核回放，不推断正式偷取结算或存档。建议工具在开窗、重开后检查变换，退化才按宿主可用尺寸恢复，保留原焦点、按键与账目断言。

## QA-Faithless-Scout · T26 首动文字 P3

[#1758](https://github.com/oZlUche/packsoudc/pull/1758) 0c65ed3bd，代码 347904fb7。图形运行 -s clock.gd -- 截图目录，1600×1000，中英各开「只受持续伤害」与普通样本，选普通偷袭并全部揭晓。核对左右选择对应的报告文本及截图。

- 只受持续伤害时，1.2 秒敌方未自主出手，2.4 秒乘机 +8。两组摘要却都写「敌早 1.2 秒」或「foe 1.2 s earlier」。普通对照在 1.2 秒有出手，乘机 +4，摘要相符。
- p07_trial_initiative.gd 的 SC_DOT 事件为 F_DOT，foe_at 来自预计时刻。窗口 first_line 直接将预计时刻表述为已发生。应标明预计与实际，未出手时不宣称已先动。未发现本例数值错误，未核所有提示层、其他字号或正式战斗。

## 环境与范围

Godot 4.7.1.stable.official.a13da4feb，候选分开导出，相同资源复用导入缓存，每进程独立 HOME。PACKSDC_TEXT_SIZE=large，图形使用 Xvfb 1920×1200、Mesa llvmpipe、gl_compatibility、Dummy 音频。观察脚本移除 .txt 后用 -s 运行。3 次导入、8 次定向进程均退出 0，无 SCRIPT ERROR。仅 T21 默认无头出现上述引擎报错。VSync 提示属虚拟显示环境。观察脚本无套件覆盖计数。共享目录未挂载，原始日志与截图见工作区 /workspace/qa-1767.zip。未跑阶段全量、真人与实机。
