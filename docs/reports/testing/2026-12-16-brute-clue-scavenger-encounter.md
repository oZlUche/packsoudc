# P07 · 蛮神压怒实战与拾荒者强制遭遇

2026-12-16，主线独立核验。**压怒线索、试用和暂存时序可继续开发。发现写入与偏好解锁暂缓，重开选牌有引擎报错。拾荒者遭遇前后展示通过演练交接。** 两个分支各自验证，未合流，未开放正式角色。

## 提交与复现

Godot `4.7.1.stable.official.a13da4feb`，每版按下表 SHA 提取项目资源、代码和测试，隔离 HOME，先运行 `godot --headless --import`，均退出 0。定向命令为 `godot --headless -s res://tests/run_tests.gd -- <筛选串>`。下列计数有重叠，不相加。

| 提测代码 | 对照基线 | 筛选串 | 主线亲测 |
|---|---|---|---|
| [L1-10 A1](https://github.com/oZlUche/packsoudc/commit/a4416ef5ee7b79d28e1283763858fde6ebd2ddf5) | `3c2bc9731` | `/test_p07_brute_delay_run` | 2 套 71 项，退出 0 |
| [L1-10 A2](https://github.com/oZlUche/packsoudc/commit/7f9fcf2f7e5223dddfb26b066656e78b67dd829b) | `a4416ef5e` | `/test_p07_brute_delay` | 4 套 258 项，退出 0 |
| [L2-08 A2](https://github.com/oZlUche/packsoudc/commit/2711b09ac2322290cb400e520a20491b9497e262) | [上次已验](2026-12-16-feint-scavenger-choices.md) `90a4b8b33` | `/test_p07_scavenger_return` | 3 套 1028 项，退出 0 |

图形使用 Xvfb、Mesa llvmpipe，中文大号和英文中号。分别设置 `PACKSDC_TEXT_SIZE=large` 和 `medium`，以 `godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/<工具> -- <参数>` 运行。截图仅用于本轮核读。下文给出步骤、读数及源码定位。

## [L1-10](https://github.com/oZlUche/packsoudc/pull/1590) · 先看到错过的出手，再试压怒

[流程用例](https://github.com/oZlUche/packsoudc/blob/7f9fcf2f7e5223dddfb26b066656e78b67dd829b/tests/ui/test_p07_brute_delay_run_flow.gd) · [构造对照](https://github.com/oZlUche/packsoudc/blob/7f9fcf2f7e5223dddfb26b066656e78b67dd829b/tests/run/test_p07_brute_delay_run_live.gd) · [图形工具](https://github.com/oZlUche/packsoudc/blob/7f9fcf2f7e5223dddfb26b066656e78b67dd829b/tools/p07/p07_brute_delay_run_shot.gd)

1. `p07_brute_delay_run_shot.gd -- <输出目录> zh|en`。打开候选，种子 38，安德烈乌斯奉蛮神，出生点 7。工具把生命上限调至 10000，辅助进入普通选牌。第一战 0.6 秒受击掉 4 生命，得 2 层，4.6 秒散去。期间 14 次出手，最后一次 4.2 秒，下一次 4.8 秒。
2. 附属位提示先得 1 层、2 秒后再得 1 层并持续 4 秒。跳过不改变三张牌与局内随机流，同次重开不再附。下次接受后试用状态落盘。每种语言 A1 四帧、A2 七帧，四次均退出 0。重开选牌后选择原牌时出现失效回调，A1 每次一条，A2 每次两条。下一战 0.6 秒先得 1 层，中文 2.6 秒看到暂存的 1 层生效，两种语言实读 entered=true、found=false。英文第六帧误定位到 0.6 秒的伤害行，不能作为转入画面证据。
3. 构造复核 8 层拆 4 和 4，3 秒延后段生效且不重复播报获得，5 层拆 3 和 2。2.4 秒倒下、4.5 秒短战、仅有层数无增伤均未记发现。6 秒样本返回计算差 0.8，现码记发现。这个断言只说明当前实现会记，未证实实际多扣。万神院展示和下趟偏好使用受控账号状态，不能证明自然获得。
4. [QA-Brute-Delay](../../collaboration/qa/未解决区/QA-Brute-Delay.md) 接收发现差额与选牌重开证据。四组图形均有软件驱动垂直同步提示。仅影响相应路径，继续 [L1-11](https://github.com/oZlUche/packsoudc/pull/1605)。[QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md) 汇总退出日志，未推断多局泄漏。

## [L2-08](https://github.com/oZlUche/packsoudc/pull/1585) · 遭遇结束才展示

相对上次六个文件有变。核对[等待中的实物和重判](https://github.com/oZlUche/packsoudc/blob/2711b09ac2322290cb400e520a20491b9497e262/core/run/faith/p07_scavenger_return_practice.gd#L650-L674)、[待选读回对照](https://github.com/oZlUche/packsoudc/blob/2711b09ac2322290cb400e520a20491b9497e262/tests/run/test_p07_scavenger_return_cards.gd#L439-L467)、地图标记、窗口和[重放](https://github.com/oZlUche/packsoudc/blob/2711b09ac2322290cb400e520a20491b9497e262/tools/p07/p07_scavenger_return.gd)。

- `p07_scavenger_return.gd -- --replay --shot=<输出目录> --lang=zh|en`。两组各 32 步、31 帧、0 不符、退出 0。抽查第 27、28 帧。B 趟种子 663，2 号点遭遇中仍显示本章 2/3，未见新实物、拾取键或本次结果。结束后显示 3/3，铜矿石、陶罐出现在原点，时间仍为 8。全局随机流、物品编号及受检用户文件未变，文件基线为空。
- 另跑成功后换批、落空后再找的保存恢复对照。遭遇中没有待选按钮，结束后恢复对应选择，继续与读回结果一致。演练沿用样图。遭遇取消尚无样本，按[八问](../../collaboration/推进/acceptance.md#clue-and-encounter)接入。石签焦点见 [QA-Star-Reroll](../../collaboration/qa/未解决区/QA-Star-Reroll.md)。

## 证据边界

[一线简报](https://github.com/oZlUche/packsoudc/blob/2831a696c594ccc5f4b2eea6723ce566b34cad34/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-10-brute-clue.md)所列全量针对 `3e974c910`，退出 1。[二线记录](https://github.com/oZlUche/packsoudc/blob/ffb7dbec5c8c1189eeb4dd407386be72476ddebf/docs/collaboration/推进/工作中/claude-2/P07-L2-08.md)所列快速档 `2711b09ac` 退出 1。两项均引自开发自测，不抵独立全量。主线未跑全量，未验持续伤害归属、嵌套出手、跨分支组合、正式地图拾荒、实际负重与开场盾。真人和实机均未测，留待统一验证。
