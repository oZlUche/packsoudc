# 12 月 16 日 · 探头与趁乱脱身写档、回执与假退复测

main 3db9aeda2，接 [#1686](2026-12-16-qa-fix-receipts.md)。主线已将 [#1597](https://github.com/oZlUche/packsoudc/pull/1597) 合回 L2-07，209407436 和被测头无文件差异。#1680 仍为 464bbb17c，整理写阻退回未解除，未重复跑旧版。#1689 为设计裁定与交接，未指定新阶段候选。三个被测分支均未合流。

## QA-Action-Ledger · P1 待返修

[#1677](https://github.com/oZlUche/packsoudc/pull/1677) L1-18 A1，62d03239b、567597ac8，头 981f76b5a 只追加图。候选开关开启，以原测试夹具构造持牌及到达条件，在隔离档存盘成功后用空目录占住 AtomicFile.tmp_path。正常支付对照与写阻分开。新增探针 41 项中 8 项失败，包含同一缺陷的多次断言。

- 01S3 站在目标相邻点探头 3。正常保存后耗时、已付、洞察都是 3。阻写后 ten_probe 仍返回空串，内存也变成 3。解除写阻后同目标再试返回 probed，继续游戏三值均回到 0。直接继续游戏对照也回到 0。
- 01S5 首手取物、全拿、回战前，显式成功保存后才阻写。chaos_escape 四组均返回 ok=true。概率与取样分别为 75/75、75/33、60/53、60/3。首组切战斗，后三组切地图，解除写阻继续游戏均回战前且可再次尝试。具体掷值可能随局变化。
- 应在存盘成功后再返回成功、切页或开战。若失败，恢复到本次确认前，保留已完成整理，恢复手动重试。只阻断对应存读路径。未证明永久坏档或物品复制。详见[原单](../../collaboration/qa/未解决区/QA-Action-Ledger.md#ten-write)。未测归零、猎手追击和正式旧档。

## 独立复测通过，交主线合并

- [#1688](https://github.com/oZlUche/packsoudc/pull/1688) cf07e13c3 → 52db1a747，目标 collab/p07-l1-15-battle-receipt-r1。实际同步支付带身份。复用上轮同点和异点构造，首战 40 已入账，重复和晚到均拒绝，第二场未入账时仍为 0，正确回执记 17，共两行，钱包 128。直接调用 pay 构造回执不另发钱。未带身份的兼容调用仍可填写当前同点空行，不代表支持无身份乱序。中英大字号各六帧，支出前 115，花 10 后第二帧顶栏、战果行与 STEP spent 都为 105，本战 +27，重开只剩余额。未测最终合流布局、拖放、八列、窄窗及重入支付。
- [#1690](https://github.com/oZlUche/packsoudc/pull/1690) d48243261 → c4a03dd71，目标 collab/p07-l2-13-action-choice-r1。除原图形套件，独立向视口发送 Tab 和 Enter 的按下及释放事件。中英各三档，失手后从开战按一次 Tab 到假退，未选未付，回车打开确认，焦点仍在假退，演练状态不变。结合[原范围](../../collaboration/qa/已复测/QA-Action-Feint.md)归档。未测正式地图和物理键盘。

## 运行与证据

Godot 4.7.1.stable.official.a13da4feb，Linux 隔离副本，每进程独立 HOME。三份无头导入退出 0。图形 Xvfb 1920×1200×24、OpenGL3 llvmpipe、Dummy 音频。套件用 -s res://tests/run_tests.gd -- 过滤串。下表脚本均用 -s，探针复制时去掉 .txt 后缀。

| PR | 入口 | 结果 | 退出码 |
|---|---|---|---|
| #1677 | 无头 /test_p07_andreus_ten.gd | 68 项通过 | 0 |
| #1677 | tenwrite.gd 放 tests/run/test_qa_tenwrite.gd，按文件名无头过滤 | 8/41 失败 | 1 |
| #1688 | 图形 battle_receipt、无头 page.gd | 125 项及两组原复现通过 | 0、0 |
| #1688 | PACKSDC_TEXT_SIZE=large 图形 res://tools/p07/p07_battle_receipt_shot.gd -- 输出目录 zh 或 en | 12 帧 | 0、0 |
| #1690 | 图形 qa_action_feint_focus、action_choice、keys.gd | 33、2347 项及 6 组按键通过 | 0、0、0 |

各套件报告跳过与未覆盖均 0。写阻是预期负向输入，业务状态未回滚为缺陷。Xvfb 同步和退出资源清理日志另列，不计为断言失败。未执行阶段全量，真人与实机未测。

[探针](evidence/2026-12-16-qa-probe-receipt/) · [输出摘录](evidence/2026-12-16-qa-probe-receipt/results.txt) · 工作区原日志与取帧 /workspace/qa-1690.zip
