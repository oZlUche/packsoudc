# MOD-02 最终面板与 main 模块开关

2026-12-17 · 主 Codex 独立定向核验 · [三次图形运行的完整输出](evidence/2026-12-17-mod02-panel-check/results.txt) · [接线答复](../../collaboration/推进/acceptance.md#bag-to-run)

Linux，Godot 4.7.1 stable a13da4feb，Xvfb、Mesa llvmpipe。两个提交分别导出并隔离用户目录和导入缓存。各自先执行 `godot --headless --import`，均退出 0。以下按运行顺序列命令，均在对应工程根目录执行。驱动不支持切换垂直同步，未阻断回放。

## MOD-02 · 最终图形增量通过

[#1787](https://github.com/oZlUche/packsoudc/pull/1787) · [ba77d580d25ea4deac5ea37fe13a4534a65fef05](https://github.com/oZlUche/packsoudc/commit/ba77d580d25ea4deac5ea37fe13a4534a65fef05)。相对[上轮 4ed975129](2026-12-17-p07-waymark.md)只补测试 UID 和演练窗口参数改名，逐行核对 open 和 start 传参一致。至交件头 e5b4731a2 仅追加交件记录和证据。核心与中文路线沿用上次结论。

```sh
xvfb-run -a -s "-screen 0 1920x1200x24" godot --rendering-driver opengl3 --audio-driver Dummy --script res://tests/run_tests.gd -- /ui/test_p07_bag_plan
PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1200x24" godot --rendering-driver opengl3 --audio-driver Dummy --script res://tools/p07/p07_bag_plan.gd -- --replay --lang=en --size=1280x1000
```

两次均退出 0。界面 1254 项通过，英文大字 24 步无差异。预设沿用、单场改选、第三场失效直接开战，三战共确认三次。换同名武器不转绑，改信保留未用意向，换敌清空本场覆盖并按新敌情重算。返回焦点、物品编号、随机流与用户文件符合预期。演练样例未接实局，交 MOD-03 验证。无头送键仍按[原单](../../collaboration/qa/未解决区/QA-Trial-Viewport.md#bag-plan-02)追踪，不以图形通过代替。

## main · 已有模块接口可供后续接线

[#1794](https://github.com/oZlUche/packsoudc/pull/1794) 和 [#1795](https://github.com/oZlUche/packsoudc/pull/1795) 合入后的 [df2d6ca138275d45968c9062003f9a6664679746](https://github.com/oZlUche/packsoudc/commit/df2d6ca138275d45968c9062003f9a6664679746)。核对 GameFlow 保存失败回滚、续玩读取共享设置及 RunState 暂停数据。

```sh
xvfb-run -a -s "-screen 0 1920x1200x24" godot --rendering-driver opengl3 --audio-driver Dummy --script res://tests/run_tests.gd -- test_run_modules test_module_settings
```

退出 0，模块 262 项、界面 45 项通过。逐项暂停恢复 16 项，核倒计时、猎手与侵蚀分别冻结，已托付物品保留归属，暂停时抵达暂存节点、恢复后没有复制。读档按当前设置，重新创建流程实例后恢复经验。面板核开发模式双语说明、模拟玩家模式隐藏、磨损立即暂停并落盘、恢复原实例和两次 Esc 返回。

- 预期负例含错误 ID 和设置保存失败，分别拒绝与回滚。未发现本组玩法断言偏差。
- 退出时仍有对象、资源、纹理和分配器错误，已补 [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#run-modules-exit)。未证明实际游戏持续泄漏，退出清理尚未通过。
- [配置跟随](2026-12-17-module-follow.md)和[开发面板](2026-12-17-module-panel.md)的其他回归与三档鼠标记录仅引用。本次未逐项鼠标点击、未验全部组合、导出包、真人及实机，未做阶段全量。后续按[接线修订](../../collaboration/推进/发布/模块化核查与分批改造.md#switch-follow)继续。
