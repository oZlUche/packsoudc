# P05-3 金档准备 · 来源与模拟制作

主 Codex 独立定向通过。对应 [#1354](https://github.com/oZlUche/packsoudc/pull/1354) 的 [88a15598e](https://github.com/oZlUche/packsoudc/commit/88a15598e7ca5e98a174c33c003811591a6185f4)。核对了 2ddaf548d 以来目录校验和金档测试变化，至 [d8e1695f8 简报](https://github.com/oZlUche/packsoudc/blob/d8e1695f8/docs/collaboration/推进/2026-12-14-claude-P05-3-gold-prep-2.md) 只增文档。正式金档仍关。

## 实测

1. 用标准套装、种子 86 走到 41 号节点，击败大魔导师。检查待拾取大魔导杖的 UID、定义与 loot 来源，程序移入背包，携原件走到撤离点并执行 GameFlow.extract。存盘重载后仍有资格。测试将血量设为 10,000，重载后补设铺级与法杖工艺各 3 级。正式名单仍拒绝，切换到测试规则才允许制作。
2. 模拟开放时，稀有度 2 的棱晶、上锁的紫晶柱和纯尘均不能替代合格宝石。解锁紫晶柱后混料消耗该件，木头格与秘银锭各补两份，核对工钱、尘和成品，棱晶保留。中英界面检查提示、按钮、报价和实际提交，恢复正式规则后做法键消失。界面用例单独建档。
3. 模拟开启时核对 15 张专属配方排除集合，误列专属或材料锭、遗漏新金配方均触发预期校验失败。未发现本轮玩法失败。

## 复现与日志

Godot 4.7.1.stable.official.a13da4feb。隔离 HOME 与 TMPDIR，导入前按 Git 内容校验 12,730 个文件，无额外 gd 脚本。

```sh
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_gold_prep
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy --path . --script res://tests/run_tests.gd -- /test_p05_gold_prep_ui
```

三条命令退出码均为 0。[无头](evidence/2026-12-15-gold-prep-core/headless.txt) 87 项逻辑与 20 项界面通过，[图形](evidence/2026-12-15-gold-prep-core/graphics.txt) 复跑同一组 20 项通过，均无跳过。无头退出仍有对象及资源未释放日志，与[紫档](2026-12-14-p05-purple-batch-core.md)同类，未查明归因。软件渲染不支持设置垂直同步。无脚本错误。

未验证正常血量胜率、掉率、正式开档后的 B5 和 B10、三档字号布局。真人与实机待统一验证。紫档经济测试由检验线复核，未重跑全量。下一步在正式放行开发后验证实际配置和经济差异。
