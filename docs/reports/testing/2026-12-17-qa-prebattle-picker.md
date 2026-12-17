# 战前预览、地图遮罩和试摆选单复测

2026-12-17 · main 07f66e438 · Godot 4.7.1.stable.official.a13da4feb。**#1721 的战前编号和 #1708 的鼠标补项均通过，可交主线核验合流。** #1714 选单布局通过，双盾返回提示按 T07 跟进。未合并候选，未作阶段放行。

## [#1721](https://github.com/oZlUche/packsoudc/pull/1721) · QA-Enemy-Preview-UID

修复 f5cf0bda6，头 74e1f628a → main。与 07f66e438 的游戏及测试差异仅 node_events、prebattle_screen 和对应 UID 测试。

- 无头 test_qa_enemy_preview_uid.gd 554 项通过。将[原复现脚本](evidence/2026-12-17-qa-ten-write/regular.gd.txt)放入 tests/run/test_qa_regular.gd，9 项通过。free_mode 种子 38，节点 2。直接开战和连读三次再开战均从 1 到 6，连读后退回仍为 1。修前连读单独消耗 15 个正式编号。
- 图形 real.gd 放入 tests/ui/test_qa_real.gd，23 项通过。标准装备，种子 2，入口 7 走到 17。实际战前界面刷新三次、退回、重进再刷新三次，三件敌方物品均使用 1073741825～1073741827，正式下一号一直为 7。开战进入回放后为 12。未覆盖无待战数据的备用显示入口和 L1-14 钉住。修复方全量脚本退出 1 的警告门未在本轮重跑。

## [#1708](https://github.com/oZlUche/packsoudc/pull/1708) · QA-Action-Ledger

层级改动 40f709dee，头 a045f039d，目标已改为 collab/p07-l1-18-andreus-ten-r1 的 0ecdd7064，含 #1718 和 #1699。实际测试树 3f54fc3d36595d68d832f92d46a8e78f4888493d。图形 test_qa_probe_focus_ui 57 项通过。[键盘原脚本](evidence/2026-12-17-qa-ten-join/check.gd.txt) 用 zh modal，选牌窗下没有支付。

- mouse.gd 使用输出目录、zh 或 en、modal、probe 四个参数。实际 1280×800，逻辑 1600×1000，大字 1.25。种子 38 选目标 20 付 2，阻写失败后保留自动弹出的选牌窗，立即解除阻写。点击背景付 1 和确认，控件仍在遮罩下，鼠标命中 LevelPick，仍选 2，耗时 0、洞察 1、支付 0。另强制刷新并用 failed 恢复选档后重复点击仍不误付。关窗主动点确认一次，继续游戏后耗时 2、洞察 3、支付 2，正式下一号全程 40。
- 末参换 stay，中文走到战点并免费逃跑。选牌窗可见时人为移除已脱身控件再刷新，实点重建的「再次挑战」中心，仍在地图、无待战。关窗后同点回到战前。该场景未注入写失败，未测英文脱身、多层叠窗及教学浮层。

## [#1714](https://github.com/oZlUche/packsoudc/pull/1714) · QA-Trial-Picker-Fit

代码 31d5234c3，头 015745c70。无头 /test_p07_trial_picker 178 项通过，旧祖先调用错误 0 次。仍有 32 次锚点尺寸警告。另用 layout.gd 图形实测，中英 × 小中大 × 720 或 460 宽，高 420。前置 12 行模拟目标，将真实双盾置于末行。布局稳定后核窗口尺寸、滚动区可见矩形、控件可用性与鼠标命中。12 组均能点末行、去试试、返回选单后点固定返回，共 36 次命中。图形运行无该锚点警告，未见受测按钮遮挡。

**P3 返回提示**。双盾窗口的 lead_pair 在两个来源都写返回单盾。调用窗口的 _close 后，单盾入口回到单盾，选单入口回到选单原行。中英均复现。建议随 T07 按实际来源显示。未核后续接线版本或双盾内部返回键的物理点击。

## 运行与限制

隔离副本，各进程独立 HOME。无头用 godot --headless -s res://tests/run_tests.gd -- 过滤器，图形改用 Xvfb 1920×1200、OpenGL3、Mesa llvmpipe、Dummy 音频。独立脚本去掉 .txt 后用 -s 运行，探头设 PACKSDC_TEXT_SIZE=large。三次导入、上述正式套件和有效观察脚本均退出 0，套件跳过及未覆盖均 0。按逐帧数据判断操作结果。

初版 fit 向嵌入子窗直接投递鼠标未命中，退出 1，工具误差。改为加窗口位置后从根视口投递，单组 try 退出 0 后重跑全部 12 组。阻写为预期负例。退出时资源和渲染清理、VSync 告警不计为玩法失败。[输出节选与脚本](evidence/2026-12-17-qa-prebattle-picker/results.txt)同目录，完整日志在工作区 /workspace/qa-1725.zip。#1680 464bbb17c 仍返修，#1601 360af4397 未变。#1716 协防冲突留整合时核。真人、实机及阶段回归未测。
