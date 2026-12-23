# L1-18 探头回滚与首击预演合流补验

2026-12-17 · main 2e023fb5c · [主线移交](../../collaboration/qa/未解决区/QA-Action-Ledger.md#ten-join)。**建议暂缓合入 #1699**。P1 写档回滚本身通过，但新合流路径每次恢复选档都会消耗 5 个正式编号。未观察到重号、物品丢失或扣时重复。仅影响该合流，其他开发继续。

| 版本 | 路径 | 正式下一号 | 耗时 / 洞察 / 支付 |
|---|---|---|---|
| [#1677](https://github.com/oZlUche/packsoudc/pull/1677) 534e8544e | 选 1、3、2，刷新地图 | 40 → 45 → 50 → 55 → 55 | 一直 0 / 1 / 0 |
| [#1699](https://github.com/oZlUche/packsoudc/pull/1699) dcbe2c133，含上述目标 | 同操作再用鼠标选 2 | 55 → 60 | 0 / 1 / 0 |
| 同上 | 两次阻写，分别重建地图 | 60 → 65 → 70 | 均为 0 / 1 / 0 |
| 同上 | 解除阻写，手动确认一次，继续游戏 | 70 → 70 → 70 | 均为 2 / 3 / 2 |

种子 38，出生点 7，目标 20，七张牌和一处暗记按 A2 工具构造。保存后用同名目录占住临时档。两次失败探头控件实例均变更，保留目标与付 2，提示保存失败，预演均为倒计时 60 → 58、洞察 1 → 3、敌方首击 1.0 → 1.8 秒。成功清提示。对照与读回后分别进入同一节点，编译敌方并用种子 7 模拟 8 秒，首次 ITEM_FIRED 为 1.0 和 1.8 秒。0.6 是未计初始洞察的基础时刻。

原目标 choose 调用 foe_first，每选一次分配 5 号，单独刷新未增加。合流增量是 failed 自动重选，失败也会重复触发。按 [QA-Enemy-Preview-UID](../../collaboration/qa/未解决区/QA-Enemy-Preview-UID.md#ten-first) 在 L1-18 接入只读预览，保留实战分配。修后复核切档、连续阻写时下一号不动，并对照实战。主线 #1693 的入口不在此分支，不重复给 main 派单。

## [#1708](https://github.com/oZlUche/packsoudc/pull/1708) db4dc8089 含 dcbe2c133

- 图形 test_qa_probe_focus_ui 31 项通过，跳过及未覆盖均 0。另用 InputEventKey 按下与释放，经视口派发，未直接触发 pressed。窗口 1280×800，逻辑 1600×1000，字号倍率 1.25，有效宽 1280。中英各一轮，先结清升级选牌。外部 HUD 控件 Tab 到付 1、付 2，未改档。回车选 2，焦点留在付 2，再经付 3 到确认。两次失败后新确认键均实际持焦，解除后再回车仅付一次，读回一致。英文鼠标独立对照也仅付一次。均继承前述编号问题。
- 欠选牌须另看。初次脚本提前收起弹窗，没有结清升级，失败后再收窗会失焦，不能当作无弹窗回焦失败。保留重建时的弹窗再观察，探头未抢焦，弹窗可见但当时没有控件持焦。
- **P2 退回 #1708**。保留选牌窗，从无焦点按 Tab，依次落到背景 HUD、目标 20 的 Pay1、Pay2。回车选 2，再 Tab 两次到 Confirm。解除阻写，弹窗仍开着，按回车后耗时 0 → 2，洞察 1 → 3，已付 0 → 2。中文 check 在第 47 帧只确认一次，英文 confirm 在第 45 帧确认，第 47 帧再次按键前已支付。另一路多按一次 Tab 到目标 29，回车可改背后选档。应阻止背景交互，仅不主动抢焦仍不足。

## 复现材料

Godot 4.7.1.stable.official.a13da4feb，独立副本、每次单独 HOME，Xvfb 1920×1200、Mesa llvmpipe。三次导入和各脚本退出均为 0。观察脚本根据输出判定，退出 0 不表示断言通过。临时档阻写是预期负例。退出时资源、渲染清理和 VSync 告警另列，未计入游戏失败。

[逐帧输出和退出码](evidence/2026-12-17-qa-ten-join/results.txt) · [隔离脚本](evidence/2026-12-17-qa-ten-join/)。将脚本去掉 .txt，在对应版本工程根目录运行以下命令，替换脚本、语言、模式及独立输出目录。

```sh
PACKSDC_TEXT_SIZE=large LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s /tmp/check.gd -- /tmp/output zh modal
```

- 目标版和 #1699 分别用 probe 的 zh base、zh mouse。#1708 用 clean 的 zh/en key，focus 的 en mouse。弹窗用 check 的 zh modal、confirm 的 en modal、under 的 zh modal。脚本开局先收起未结清的选牌窗模拟欠选牌，失败重建后不再收起。图形套件入口为 res://tests/run_tests.gd -- test_qa_probe_focus_ui。
- 原日志及截图留工作区 /workspace/qa-1710.zip，共享目录未挂载。未重跑不变的脱身、#1680 或 #1601。#1677 命中附着、改信差集和正常起点提示按 [13 号单](../../collaboration/qa/未解决区/QA-Faithless-Scout.md#ten-impact) 另排，未作缺陷判定。真人、实机与阶段回归未测。
