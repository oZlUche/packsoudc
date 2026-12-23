# P07 · 偷取整理、胜利结算与十牌三趟演练

2026-12-16 · 主线增量验收。接[首手与选牌](2026-12-16-p07-theft-and-ten-slots.md)。仅两份默认关闭的候选，未合流。正常路线可继续开发。**偷取中途恢复、写档失败与同号换手暂不放行。**

## 版本和复现

| 任务 | 代码 | 差异与证据 |
|---|---|---|
| [L1-17 #1669](https://github.com/oZlUche/packsoudc/pull/1669) | [64e7d0f2f](https://github.com/oZlUche/packsoudc/commit/64e7d0f2fd93e85e4479c16519d2139be9de6579) | 相对 fb06fdf35 新增战前操作、选物、整理返回和后续手序。[简报](https://github.com/oZlUche/packsoudc/blob/1859e47f1d0c2eb2817955b9e9f79f39c21bec61/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-17-theft.md)仍记 A1，A2 版本由[下一单](https://github.com/oZlUche/packsoudc/blob/c13cb8a2889b848a1b6660d58bf092347b45c9d9/docs/collaboration/推进/工作中/claude-1/P07-L1-18.md)确认。1859e47f1 只补图片 |
| [L2-17 #1674](https://github.com/oZlUche/packsoudc/pull/1674) | [0791247f8](https://github.com/oZlUche/packsoudc/commit/0791247f85b65c9524d432c9ef0058332b43f705) | 相对 8d260edc9 增加侦察、组合、窗口和上游模块。c35aeee76 只补[表格及回放证据](https://github.com/oZlUche/packsoudc/tree/c35aeee76b6ac19b7fb2b54691b3a61356a3e329/docs/collaboration/推进/工作中/claude-2/P07-L2-17-evidence) |

Linux，Godot 4.7.1.stable.official.a13da4feb。分别从代码提交导出 project.godot、assets、data、ui、core、tools、tests。每条命令独立 HOME 和 XDG 数据、配置、缓存。两份 `godot --path . --headless --editor --import` 均退出 0。无头前缀 `godot --path . --headless --script`，图形前缀 `xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy --script`，Mesa llvmpipe。均从项目根运行。

| 项目 | 脚本及参数 | 结果 | 退出码 |
|---|---|---|---|
| 一线图形 | `res://tests/run_tests.gd -- /ui/test_p07_theft_settlement_flow` | 1 套件 20 项通过 | 0 |
| 二线无头 | `res://tools/p07/p07_andreus_combos.gd -- --a2` | 15 路线，忽略空行与引擎标题后与提交表一致 | 0 |
| 二线无头 | `res://tests/run_tests.gd -- /run/test_p07_andreus_combos_trip /run/test_p07_andreus_combos_scout /run/test_p07_andreus_combos_dodge` | 80 + 62 + 49 项通过，含闪避事件对照 | 0 |
| 二线图形 | `res://tests/run_tests.gd -- /ui/test_p07_andreus_combos_ui` | 1 套件 870 项通过 | 0 |

## 主线实测

**一线**　[图形流程](https://github.com/oZlUche/packsoudc/blob/64e7d0f2fd93e85e4479c16519d2139be9de6579/tests/ui/test_p07_theft_settlement_flow.gd)种子 38，按夹具提高生命上限以保证打赢。先走普通战点直接战斗，另一局同点核偷取键后调用页面动作，首手 100%，机会 3 → 2。发出选物按钮信号，进入战利品页仅一件，全收后回原战前，下一手 70%、溜走 100%，偷袭不可用。开战后由流程辅助推进，打赢比对照少所取那一件。比较的是排序后的道具 ID 和位置，没有直接核遍历顺序、全部实例状态或手动点击命中区。

**二线**　[侦察](https://github.com/oZlUche/packsoudc/blob/0791247f85b65c9524d432c9ef0058332b43f705/tests/run/test_p07_andreus_combos_scout.gd)地图核首次接敌前暗记 2/1/1/0、先探再绕路和留点换向。拒绝不邻接移动、远距探头、无倒计时等属于预期负例。[三趟](https://github.com/oZlUche/packsoudc/blob/0791247f85b65c9524d432c9ef0058332b43f705/tests/run/test_p07_andreus_combos_trip.gd)与[窗口](https://github.com/oZlUche/packsoudc/blob/0791247f85b65c9524d432c9ef0058332b43f705/tests/ui/test_p07_andreus_combos_ui.gd)核中文和英文操作、三档字号布局及焦点。

1. 两处暗记加探头 3，洞察 5，抢先偷袭后剩 140，敌我首动 3.2 / 0.9 秒。
2. 眼力选物后，种子 20261227 趁乱脱身留点，20261224 失败进入战斗再求饶。表中「偏差」是刻意选的失败种子，不能用来估算概率。
3. 假退前两次合格出手必闪，三段同一次只用一次。持续失血打断先手。演练报价 100，估价 70 抵 105 后关闭讨价，换 40 后可用一次机会讨价。

[使用记录](https://github.com/oZlUche/packsoudc/blob/0791247f85b65c9524d432c9ef0058332b43f705/core/run/faith/p07_andreus_combos_trip.gd#L552-L580)按各路线实际使用取并集，应测与使用均 10，差集为空。先手准备、躲藏、假退仅由固定战斗事件演示，其余七张走上游或技能接口。此结论仅适用于演练。

## 引用、异常与未覆盖

- [检验线 #1678](2026-12-16-qa-theft-resume.md)已在一线同一版本复现正常写档后整理恢复异常、写失败后状态未回滚及同号换手。未证明复制或永久丢物。跟进 [QA-Action-Ledger](../../collaboration/qa/未解决区/QA-Action-Ledger.md#settlement-17)，主线未重复跑故障探针。原池顺序、脱身、窄版与求饶计算的通过范围限各自修订。
- 二线取用的原池和手序文件与 7cc5550f6 相同，不含 #1671 和 #1663 的两份修订。实局按已核版本区分来源。抵价文件与 6791eccb3 相同，正式钱包、扣次和存读仍须另验。
- 所跑套件均报告跳过 0。图形环境提示不支持调整垂直同步。一线退出出现 RenderingServer 空值、RID、纹理、ObjectDB 11899、资源 6268，计数与[已有样本](../../collaboration/qa/未解决区/QA-Earth-Preview.md#theft-exit)一致。记录为退出清理现象，不能推断局内增长。
- 本次未亲测一线多手失手及弃置分支、留点后存退、实际十牌战斗、完整回归、真人体验和实机。后续按[交接裁定](../../collaboration/推进/acceptance.md#theft-return)推进。
