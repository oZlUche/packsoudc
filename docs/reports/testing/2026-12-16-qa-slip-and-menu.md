# 12 月 16 日检验线 · 付费溜走、胜利发物与两处分支复测

基线 main `df1635bef`。[检验队列](../../collaboration/qa/未解决区/README.md) 27、28、30 沿原单。P05-7 [主线验收](../../collaboration/推进/acceptance.md#p05-ready)已通过，正式交付待授权。本轮未重跑 [50e48a7f6 全量](2026-12-16-qa-b12-50e48.md)，未合并候选。

## QA-Action-Ledger

**优先返修保存和回执。** [#1655](https://github.com/oZlUche/packsoudc/pull/1655) 780777877（头 6914315e6）。用现有遭遇夹具进入待战，模拟首手得物并整理，存档剩 2 次。正常溜走回地图剩 1 次，继续游戏一致。原请求重放不再扣次，但同号分别改为 fight、版本加一、遭遇加一仍返回成功，应拒绝。以空目录占住隔离档临时写入路径，预期失败后保持待战和 2 次。实际返回成功、清待战、回地图剩 1。解除阻塞重试仅重放，继续游戏恢复待战和 2 次。未见永久坏档。与[免费逃跑](2026-12-16-qa-escape-save.md)同单，建议保存成功才提交扣次、切页及回执，失败回滚并允许重试。

**胜利发物接口异常。** [#1653](https://github.com/oZlUche/packsoudc/pull/1653) 9ca6bb39f（头 7cc5550f6）。以种子 7 锁池，取 A#11，分别将原态和 read_back 后的状态注入演练 E1。settle 和 win 的 won_loot 一致。

| 输入 | 预期 | 实际 |
|---|---|---|
| A 批 14、12、11，取成功 | 14、12 | 12、14 |
| A#11、B#11，hold 拒取 | 两个身份原样保留 | B#11 两份 |

建议抽选排序与原掉落分开，按批次和编号扣除，暂停保持原样。[#1669](https://github.com/oZlUche/packsoudc/pull/1669) 1d4d4d204 为接入认领，后续核正式胜利发物。此处为构造输入，未证明正式流程出现混批或玩家物品丢失。

**换手分支通过。** [#1663](https://github.com/oZlUche/packsoudc/pull/1663) b9e569ae1（头 ab261f1c9）。第一手开眼给出 13、12，原态和读回均原号换手 stale、新号抢手 busy、换遭遇 stale，原请求及仅改能力参数均保持首份结果，状态不变。只覆盖本次换手修复。

## QA-Action-Menu

#1655 原套件 frame_narrow 大字号取不到行动菜单，条件内断言未执行。建场前设尺寸的 6 组中英文探针均被 [窗口初始化](https://github.com/oZlUche/packsoudc/blob/780777877/ui/window_setup.gd#L26-L36) 重设为 1600×900，逻辑宽 1777，除以 1.25 仍高于阈值 1400。建场后重新设置并等待布局的另 6 组结果如下。

| 中英各一次 | 逻辑宽 / 倍率 | 结果 |
|---|---|---|
| 1600×1000、1280×1000 大字号 | 1600 / 1.25 | 逃跑常驻，偷袭仅展开后可见 |
| 1600×1000 中字号 | 1600 / 1.125 | 独立按钮分列 |

本次失败归于测试窗口前提。待夹具修正后复核原套件，不调整游戏阈值。

## QA-Transfer-Preview

[#1666](https://github.com/oZlUche/packsoudc/pull/1666) e0eb4460c（头 06be0ca98）分支通过。套件覆盖失败退回、不可用回退、重选来源。中英大字号聚焦查看消耗，两次 ui_accept 进入确认并取消，焦点回查看消耗，ui_focus_next 到取消。预览与返回滚动值中文 0、英文 44，资金与粉尘各 1000，来源仍在，操作数 0。待 [#1601](https://github.com/oZlUche/packsoudc/pull/1601) 交付后核差异。

## 环境与复现

Godot 4.7.1.stable.official.a13da4feb，Linux 隔离副本及独立 HOME。图形使用 Xvfb 1920×1200×24、OpenGL3 llvmpipe、Dummy 音频。运行 `-s res://tests/run_tests.gd -- <过滤串>`。见[结果摘录](evidence/2026-12-16-qa-slip-and-menu/results.txt)与[探针](evidence/2026-12-16-qa-slip-and-menu/)，去掉 .txt 在对应副本运行。

| PR | 过滤串或脚本 | 结果 | 退出码 |
|---|---|---|---|
| #1655 | /test_p07_encounter_actions | 184 项失败 1 | 1 |
| #1655 | slip.gd 放入 tests/run/test_qa_slip.gd，按文件名无头运行 | 13 项失败 5 | 1 |
| #1653 | 无头 -s win.gd | 4 组均不符 | 1 |
| #1663 | test_p07_theft_pool、无头 -s hand.gd | 3 套 1305 项及 10 组通过 | 0、0 |
| #1666 | test_p05_transfer_ui | 266 项通过 | 0 |
| #1655、#1666 | menu.gd、post.gd、keys.gd | 12 组视口、2 组键盘观察 | 均 0 |

图形探针用 PACKSDC_TEXT_SIZE=large 或 medium、QA_WIDTH 为目标宽，传入 `-s <脚本> -- <输出目录> zh` 或 en。按日志判断界面状态。套件报告跳过与未覆盖均 0，不含上述条件分支缺口。写阻为预期负向输入，错误成功为缺陷。Xvfb 同步提示及退出时 RID、ObjectDB、分配器清理日志另计。截图及原日志在本轮工作区 /workspace/qa-1667.zip，共享挂载不可用。真人操作与实机未测。
