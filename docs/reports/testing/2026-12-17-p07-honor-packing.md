# P07 · 军功牌换位与同款换包

2026-12-17 · [推进决定](../../collaboration/推进/acceptance.md#packing-star) · [命令输出摘录与退出码](evidence/2026-12-17-p07-honor-packing/results.txt)

Linux，Godot 4.7.1.stable.official.a13da4feb。两个分支分别检出，各用独立 HOME。六个进程均退出 0，两个定向套件共 151 项通过，跳过 0。含上版军功牌已有路线，不能把 151 项全部算作新增覆盖。只验候选当前可测部分，无合流或阶段放行结论。

## [T11 #1728](https://github.com/oZlUche/packsoudc/pull/1728) · 换回自己的包

检出 `d13b8608bcc4a832785f9411fccf45f6896fb2b2`，代码 0030ea605，后续为记录与表。复核规则副本、对照工具与核心套件。先导入再执行以下命令。

```sh
godot --headless --import
godot --headless -s res://tests/run_tests.gd -- /run/test_p07_trial_packing
godot --headless -s res://tools/p07/p07_trial_packing.gd -- --table
```

95 项通过，A1 表 11 行零偏差。布鲁图斯样本短剑横跨 A、B，C 内有伤药。B 原位换 9001 或 9002 都保留 18 空格，先挪剑到 (0,1)、换包后放回 (2,1) 也达标。只换 A、只挪剑、换完剑只压单包、A 和 B 都换均未达标。卸 B 剩 9 格，异款替换 C 按预期拒绝并保留原盘。以上是演练的负例。尚未独立验证出发、存读、撤离、下一趟、窗口和实际账号。

## [L1-21 #1724](https://github.com/oZlUche/packsoudc/pull/1724) · 军功换位

检出 `56e99616651db109e331858891fb9bbeb4fb0ec4`。相对 6fa09d786，核对 c44002811 预览、右栏说明、棋盘标记和测试，以及后续取帧工具。空输出目录由工具创建。

```sh
godot --headless --import
godot --headless -s res://tests/run_tests.gd -- /test_p07_marcus_honor_run_flow
PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_marcus_honor_run_shot.gd -- "$out" zh
```

56 项通过，查看中文大字 4 帧。实局地图背包置两件同名匕首，银阶 3 点移至 (3,1)，空格 9 → 8，两件新受益，下一战编译连接两件。试移至 (1,2)，银阶失去两件，取消恢复。构造加 7 点到金阶 10 点，同一落点空格 8 → 8，对角保留一件、失去一件。确认后编译与读回都只连该件，没有残留悬停预测。另开铜阶局，英文文本断言与中文画面均区分圈内位置和实际受益。

未独立覆盖借包 17 → 16 → 17、从 7 点实际胜精英到 10 点、键盘搬运、多语言全字号图形和真实下一场伤害。真人及实机后测。

## 工具与引用

图形环境不支持切换垂直同步。无头军功套件和图形采集分别在结束时报告对象、资源和 RID 未释放，图形另有纹理、着色器及 RenderingServer 清理信息。[退出样本](../../collaboration/qa/未解决区/QA-Earth-Preview.md#honor-exit) 同单记录。未见上述受测路线断言失败，不据单次退出判断局内增长。

[T08](https://github.com/oZlUche/packsoudc/blob/bfbe33c798b0b6cc5425f45e6ee2435a88132776/docs/collaboration/推进/工作中/claude-3/P07-T08.md) 交件只补文档，沿用[上轮独立检查](2026-12-17-p07-honor-scout-guard.md)。[T09](https://github.com/oZlUche/packsoudc/blob/2c613451f2003495662e094a6d955d57e14be210/docs/collaboration/推进/工作中/claude-2/P07-T09.md) 的 eacd4bb26 涉及判词、重复上报及测试，已转检验线核对，未复测。两份开发自测均记快速档退出 1、警告检查退出 3，开发方归因为旧子窗口和 bake.gd 日志。主线未复跑全量，也不据此宣称回归通过。
