# P07 · 战前行动选择与钉住敌盘

2026-12-16 · [规则及接续](../../collaboration/推进/acceptance.md#action-a1) · Linux，Godot 4.7.1.stable.official.a13da4feb。按两个代码提交分别导出项目，独立用户目录，各运行 `godot --headless --path . --editor --import` 退出 0。以下均为主线运行候选自带的定向用例，不含阶段全量回归。

## [L2-13 #1642](https://github.com/oZlUche/packsoudc/pull/1642) · 可用动作和禁用原因

[9971cfb75](https://github.com/oZlUche/packsoudc/blob/9971cfb758f860a24b12be415a5f003bce986364/core/run/faith/p07_action_choice.gd) 相比 `9c4e7170c` 新增快照规则、[用例](https://github.com/oZlUche/packsoudc/blob/9971cfb758f860a24b12be415a5f003bce986364/tests/run/test_p07_action_choice.gd)、[表格工具](https://github.com/oZlUche/packsoudc/blob/9971cfb758f860a24b12be415a5f003bce986364/tools/p07/p07_action_choice.gd)及认领记录。后续 [4b3392dfd](https://github.com/oZlUche/packsoudc/blob/4b3392dfdfd78ad6f35a704130c41f0fe223268e/docs/collaboration/推进/工作中/claude-2/P07-L2-13.md) 补交判定与九问。

```bash
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_action_choice
godot --headless --path . --script res://tools/p07/p07_action_choice.gd -- --table
```

- **规则可交接**。100 项断言、1 套件，跳过 0，退出 0。表格工具退出 0，去掉引擎头两行后与[提交表格](https://github.com/oZlUche/packsoudc/blob/4b3392dfdfd78ad6f35a704130c41f0fe223268e/docs/collaboration/推进/工作中/claude-2/P07-L2-13-evidence/a1-table.md)逐行一致。工具记录全局随机流、物品编号与用户目录不变。
- **实测路径**。基础偷袭 200 → 140，七种遭遇下 42 组旧资格对照。标准章节基础 50%，取样 49 成、50 败，修正后限制 0～95%。安德烈乌斯未偷时零次仍可免费必逃，偷到后余 2/3，第二手 70%，三份踩点为 85%，有洞察封顶 95%。溜走耗一次，零次仅在满足持牌等条件时可试趁乱脱身。偷取失手可整理后迎战，不能再偷或逃。空池、隐藏生命、选物及整理期间拒绝为预期边界。
- **范围保留**。[QA-Action-Feint](../../collaboration/qa/未解决区/QA-Action-Feint.md) 记录持 01S4 时的入口差异。原流程对照未带这张牌，不能将无牌结果推广到全部持牌组合。修正效果、掉落状态和手序为演练输入，标准负重档不代表所有章节。未测 A2 操作、真实掷点、扣账、地图留点及正式读档。

## [L1-14 #1640](https://github.com/oZlUche/packsoudc/pull/1640) · 钉住后查看已知装备

[00ae9b70b](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/ui/game/p07_enemy_wealth_pin.gd) 在 [A1](2026-12-16-enemy-wealth-a1.md) 后增加敌盘只读视图、钉住刷新、侧栏及地图接线。对本次新代码运行[地图窗口](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/tests/ui/test_p07_enemy_wealth_flow.gd)与[规则套件](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/tests/run/test_p07_enemy_wealth.gd)，Mesa llvmpipe，OpenGL，Dummy 音频。

```bash
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tests/run_tests.gd -- /test_p07_enemy_wealth
PACKSDC_TEXT_SIZE="$size" xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_enemy_wealth_shot.gd -- "$out" "$lang"
```

- **交互可交接**。规则 53、窗口 79，共 132 项断言，跳过 0，退出 0。含同套件 A1 断言。直接调用悬停、钉住与刷新，未钉住只给文字。构造 7×6 和 9×6 盘，每格 36，盘面不接受鼠标、不生成物品提示。16×6 转侧栏。调整倍率触发重算，构造已清或失去情报后收盘，恢复时重新显示。候选关闭无展开。
- **图形观察**。用[取帧工具](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/tools/p07/p07_enemy_wealth_shot.gd)中英各 small、medium、large，种子 38，出生点 7，六组均退出 0，每组 6 张。逐组核第 2 张及日志，战点 26 基础 27，构造 ×1.2 和 +10% 后均显示 27 → 32 → 35。第 4 步六组日志均为内嵌，第 5 步均转侧栏，第 6 步节点 20 只提示敌情未知。抽看中英大号内嵌和侧栏，对照六组第 4 张下缘。英文三档浮窗下边框在输出图中不可见，中文三档可见。未确认物品缺失。
- **待核**。[QA-Enemy-Wealth-Refresh](../../collaboration/qa/未解决区/QA-Enemy-Wealth-Refresh.md#pin-a2) 保留上述布局、装备披露和旧版刷新对照。单次六组显示正常不证明旧问题已修复。[QA-Enemy-Preview-UID](../../collaboration/qa/未解决区/QA-Enemy-Preview-UID.md#pin-a2) 新增两处静读证据。测得展开前后净增量为 0，实现仍回写全局计数，未达到独立编号要求。
- **日志与未测**。图形环境有垂直同步提示，进程退出时有着色器、纹理、RID、ObjectDB 与资源残留，见[既有退出单](../../collaboration/qa/未解决区/QA-Earth-Preview.md#pin-a2)。未断定运行中持续增长。工具主动钉住、构造盘宽与视野，未覆盖真实指针、手柄、全部路费提示和装备权限组合、遮目标回退、真实逃跑与战后结算。真人与实机留待统一验证。

共享目录未挂载。原始日志和图留在执行环境 `/workspace/scratch/p07-check-action-9971cfb75/` 与 `/workspace/scratch/p07-check-pin-00ae9b70b/`，各含 results、tests.log，前者有 table.log，后者有语言与字号对应的目录和日志。未将原图写入仓库。
