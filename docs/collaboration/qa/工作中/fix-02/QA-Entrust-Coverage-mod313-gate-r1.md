# QA-Entrust-Coverage · MOD-313 门禁再访重复结算 · r1 · fix-02 认领

- 原单：[QA-Entrust-Coverage#decision-313-290](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md)「门禁再访和诊断包的处理范围」MOD-313 项（main 2e55a594 起），复核见 #handoff-313。12-18 19:57 UTC 经修复区调度由 fix-02 接手；认领时远端无该修复分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 一次性事件完成后旧暂离标记残留，走回可再领奖 / 再交费，r1
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-18T20:05Z
- 基线：#1838 collab/mod-10-settle-r1 69aabfad4（已含 #2250、#2270）→ 唯一分支 fix/QA-Entrust-Coverage-mod313-gate-r1 → 草稿 PR 目标 collab/mod-10-settle-r1；不改开发候选 #2257 的文件
- 写入范围：core/run/node_events.gd 选项完成处的暂离标记消费（RunState 入口只核不改，除非核出必要）、专属测试、证据、本目录记录
- 下次交接点：成功完成即消费本次旧标记；条件被拒、再次暂离、后续选择未完、撤离付不起、托付返回照旧写 / 留标记
