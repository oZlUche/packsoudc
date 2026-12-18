# QA-Entrust-Coverage · MOD-313 门禁再访重复结算 · r1 · fix-02 认领

- 原单：[QA-Entrust-Coverage#decision-313-290](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md)「门禁再访和诊断包的处理范围」MOD-313 项（main 2e55a594 起），复核见 #handoff-313。12-18 19:57 UTC 经修复区调度由 fix-02 接手；认领时远端无该修复分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 一次性事件完成后旧暂离标记残留，走回可再领奖 / 再交费，r1
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-18T20:05Z
- 基线：#1838 collab/mod-10-settle-r1 69aabfad4（已含 #2250、#2270）→ 唯一分支 fix/QA-Entrust-Coverage-mod313-gate-r1 → 草稿 PR 目标 collab/mod-10-settle-r1；不改开发候选 #2257 的文件
- 写入范围：core/run/node_events.gd 选项完成处的暂离标记消费（RunState 入口只核不改，除非核出必要）、专属测试、证据、本目录记录
- 下次交接点：成功完成即消费本次旧标记；条件被拒、再次暂离、后续选择未完、撤离付不起、托付返回照旧写 / 留标记

## r1 交件（2026-12-18）

- 代码 `645c73db8`：只改 `core/run/node_events.gd` 的 `_visited`（+3 行），新增 `tests/run/test_qa_gate_313.gd`（+ uid）。RunState 未改：`_arrived_again` 和 `GameFlow.reopen_node` 本来就先清标记再弹
- 原因：
  - 「先回地图」写下 `revisit_event`，点不算用过
  - 走回时点没用过，走首访路（`handle`），这条路弹同一事件但不清标记
  - 过门后点标为用过，旧标记仍留着
  - 之后再走回，走「回到走过的点」路（`_arrived_again`），看到标记就再弹，于是可再领 7 / 再交 30
- 修法：`_visited`（点用掉，即一次性事件做完）时消费旧标记
  - 撤离付不起在 `_visited` 之后照写，托付、再次暂离不经 `_visited`，均照旧留标记
  - 条件被拒时 `choose` 直接返回，接下一个事件的链在 `set_pending` 处返回，都不碰标记
  - 进点（`handle`）不清标记；休息点没用完不 `_visited`，照旧
- 用例（45 项）：
  - run_salve：两次暂离仍灰，条件被拒不动标记；带伤药走回首访路过门，给 7 一次；之后两次再访均不弹，仍为 7
  - run_fee：65 钱回来付 30 剩 35；再访不弹、不再扣
  - run_saves：暂离后存读，标记在、回来照弹；过门后存读，标记无、点用过，再访不弹
  - run_reopen：站着重开（同 reopen_node），过门 7 一次
  - run_clock：真实钟房三次离开，均留标记照弹（合法再访）
  - run_tutorial：tut_elite 暂离、无毒匕被拒；带毒匕「进入战前准备」后标记消费，再回来不弹
- 修前：原代码 9 项失败，exit 1（复现）
- 修后：45 项 exit 0
- 邻近：`test_qa_gate_313 test_commissions_w1_336 test_extract_revisit_1022 test_p00_baseline test_p04_a6_a12 test_safe test_node_events test_event test_game_flow test_rest test_chest test_tutorial` 共 22 套件 3723 项，exit 0
- 快速层 `tools/test.sh`：62795 项 / 461 套件通过，SCRIPT ERROR 0，EXIT 0
- warnings：0 条
- 负例：修复只有一行，去掉即原代码，9 项失败
- 未覆盖：
  - 正式内容中「暂离后在首访路完成」的其他事件逐一走查
  - 托付返回的整套页面流程（test_safe 原用例通过）
  - 界面实测与真人
  - 开发候选 #2257 的文件未动
- 证据：[docs/reports/testing/evidence/2026-12-18-fix02-mod313-gate/](../../../../reports/testing/evidence/2026-12-18-fix02-mod313-gate/)
- 下次交接点：检验线独立复测
