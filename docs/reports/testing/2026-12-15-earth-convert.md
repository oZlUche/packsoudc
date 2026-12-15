# P07-1J · 改信演练核心验收

2026-12-15 · [任务](../../collaboration/推进/发布/P07-1J.md) · [开发 PR](https://github.com/oZlUche/packsoudc/pull/1483) · [二线简报](https://github.com/oZlUche/packsoudc/blob/ccac31ca0/docs/collaboration/推进/工作中/claude-2/P07-1J.md) · [开发侧图证](https://github.com/oZlUche/packsoudc/tree/ccac31ca0/docs/collaboration/推进/工作中/claude-2/P07-1J-evidence)

**核心演练通过，允许接续开发。** 审核代码 `9c4e7170cb2193e2dd7a57ffcfd9afe46a9cef9d`，相对 `fed319a98` 新增演练逻辑、窗口、工具、两套测试和 UID。至 `ccac31ca0` 只补交接资料。仅在构造的练习局验证，正式神坛、正常远征与阶段放行另计。

## 主线独立复跑

隔离项目、独立用户数据目录，Linux Godot 4.7.1.stable.official.a13da4feb。导入退出 0。图形用 Xvfb、OpenGL 3、llvmpipe。下面重放命令按 zh、en 和 small、medium、large 组合各跑一次，截图目录分别隔离。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_earth_convert.gd
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_earth_convert.gd
PACKSDC_TEXT_SIZE=medium xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_convert.gd -- --replay --lang=zh --shot=/tmp/convert-zh-medium
godot --headless --path . --script res://tools/p07/earth_convert.gd -- --replay --lang=zh
```

- 核心 92、界面 493 项通过，各退出 0。六组图形重放各 24 步、0 差异、退出 0，各 23 帧。抽看中文中号 02、08、11 和英文大号 13、16、18 的预览、补选、结果及拒绝说明。未逐帧人工检查。图证链接引用开发侧原件，本次无共享截图挂载。
- 大地转蛮神，先查看、取消、重开再确认，重复确认不再发牌。原本体和升级各补一次，两层基础补两次。首选依次为 `god_brute_deathfight / pain / regen / haste`（后三项省略同前缀）。守护临时效果撤销，四件装备仍在。
- 蛮神转大地，含欠付的献祭质变，按质变三次、基础两次、原欠普通一次完成。依次选中 toil、toil_up、pillar、dig、pillar_sky 和 card_weapon_cost。两方向与跳过预览的同操作对照局一致，比较候选次序、等级状态、随机流、钱和物品。代码核对预览只改副本，补选沿用神坛和升级模块。
- 无信者质变位实抽三张通用牌，改信被拒。同神、无其他目标、功能关闭、出生点锁定及已改信按预期限制。已用神坛状态不重置。六组初始用户文件数为零。另在隔离 user:// 放入一份 probe.txt 再无头重放，退出 0，24 步无差异，文件数仍为一，外部 SHA-256 前后相同。未用玩家旧档。

## 限制及交接

图形环境音频设备打开失败后回退 Dummy，垂直同步不支持，未验证声音。本次未发现阻断上述演练的问题。二线另报早期 `bb7682021` 快速档退出 1，涉及独占窗口与 bake.gd 警告，未在本代码重跑快速档，不能据此判定当前全量结果。

[QA-Earth-Convert](../../collaboration/qa/未解决区/QA-Earth-Convert.md) 接特殊批次、短池、商店锁定与发掘后续。真人及实机留统一验证。二线继续 [1K](../../collaboration/推进/发布/P07-1K.md)，一线后续按 [1N](../../collaboration/推进/发布/P07-1N.md) 单独验证真实神坛试验入口。
