# P07-1N · 神坛改信预览

2026-12-15 · 主 Codex · [开发 PR #1505](https://github.com/oZlUche/packsoudc/pull/1505) · [简报](https://github.com/oZlUche/packsoudc/blob/90c7ab80d/docs/collaboration/推进/2026-12-15-claude-1-P07-1N-altar-preview.md) · [开发图证](https://github.com/oZlUche/packsoudc/tree/bdb61f683/docs/reports/testing/evidence/2026-12-15-p07-1n-altar-preview) · [裁定](../../collaboration/推进/acceptance.md#altar-review)

**正常预览、取消、状态变更后重看、一次确认与读档通过核心交接。** 实测代码 `bdb61f683d1a272c707b178bf55180563512b1d1`，父版 1J `9c4e7170c`。到交件头 `90c7ab80d` 仅四份文档变化。保留旧回调和显示边界，不放行整阶段。

## 独立复跑

从代码提交导出，隔离用户目录，在内存盘复用导入缓存后重做导入。Linux，Godot 4.7.1.stable.official.a13da4feb，Xvfb / OpenGL 3。等效命令如下，截图目录按环境替换。

```sh
godot --headless --editor --import
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_altar_preview.gd
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_altar_preview.gd
PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/altar_preview.gd -- /tmp/altar-zh zh
PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/altar_preview.gd -- /tmp/altar-en en
```

- 以上五次退出均为 0。规则 51、界面 51 项。核对切换目标反复预览后与直接改信的后续选牌、随机数、物品及存读对照。开关关闭保留一步操作。取消与 Esc 不提交，重复确认不再生效。
- 出征工具预开大地、蛮神及声望 50。种子 21 奉大地，测试经验推进选牌，选首个出生点，沿地图走到休息点 24，通过事件进入神坛。两种语言各 4 帧，日志均为 REST 24、SCREEN true。
- 预览为 6 级，移除甄选，保留精准，显示 19 件。质变补选 0、基础补选 1，原欠普通选牌 3 次。列出作废的旧候选，没给出新候选。工具追加经验后旧确认被拒，记录 `STALE true preview.stale`，重看后成功改奉蛮神。流程测试核对三类欠选，重载核对信仰、已转换标志和待选总数。
- 证据边界见[流程测试](https://github.com/oZlUche/packsoudc/blob/bdb61f683/tests/ui/test_p07_altar_preview.gd)。进入按钮用 pressed 信号，确认调用 confirm，焦点测试有替代控件。没有自然练级、物理点击、真人、实机、触屏或手柄结论。切换真实神坛后的旧回调、跨槽、物品统计口径和大号字警示可见性已交 [QA-Earth-Convert](../../collaboration/qa/未解决区/QA-Earth-Convert.md)。

## 日志和引用

未见 SCRIPT ERROR。过期拒绝是预期负例。无音频设备时回退 Dummy，退出有纹理、RenderingServer、ObjectDB、资源及 RID 清理日志，未作同路线父版归因。一线自报全量 60740 项、443 套件断言通过但进程退出 1，归因为旧窗口错误与 bake 警告。主线未复跑全量，不能按全量成功记账。
