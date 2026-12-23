# QA-Entrust-Coverage · MOD-394 付费撤离余额不足提示空括号 r1 · fix-05 认领记录

- 任务与轮次：[QA-Entrust-Coverage「请检验线按原分工去重后分别派修」MOD-394](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md)（main 10bf1bab，检验 [#2424](https://github.com/oZlUche/packsoudc/pull/2424)，[控件日志](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/evidence/2026-12-19-qa-395-416-410/play.txt)）。P3。r1
- 线程与会话：fix-05（「修复验收返修(五)」）· 会话 session_011mv65cFJFBmfKzLksshiPu
- 认领时间：2026-12-19T04:58Z
- 基线：[#1838](https://github.com/oZlUche/packsoudc/pull/1838) `collab/mod-10-settle-r1` 最新头 `30fa61dec1730ac676532f0de29fbc2d5fd21a5c` → 分支 `fix/QA-Entrust-Coverage-MOD394-Extract-Fee-r1` → PR 目标 `collab/mod-10-settle-r1`（勿合并）
- 认领前核对：远端无 MOD394 fix 分支；在途 #2397（claude-2 `collab/mod-394-coin-messages-r1`，分析器候选）不叠加。
- 写入范围：仅 `core/text/ui_text.gd` 的 `node.extract_unaffordable` 中英两条（金额标记移到句末、空格隔开、去括号），及专项测试、证据、本记录、简报。不改通用 strip、交易结算或其他文案。
- 下次交接点：交 PR 给检验线独立复测。
- 2026-12-19 交件：代码 `e6a19cd79`；[简报](../../../推进/2026-12-19-claude-QA-Entrust-Coverage-MOD394-Extract-Fee.md)；专项 48 项（修前 6 失败）、全量 63176/468 EXIT 0；等检验线独立复测。
