# QA-Entrust-Coverage · MOD-490、492 权重键规范十进制校验 r1 · fix-05 认领记录（改由 fix-05 接）

- 任务与轮次：[QA-Entrust-Coverage「12 月 19 日 · 检验线回报与两项 P2 指定分工」fix-03 专属 · MOD-490、492 合为一单](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md)（主线「事件和掉落」第 2 项；[原反例 1838.txt weights 段](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/evidence/2026-12-19-qa-494-events/1838.txt)）。P2。r1
- 改派说明：原指定 fix-03；fix-03 线程已关闭，修复区统筹 2026-12-23 09:57 UTC 改派 fix-05。认领前核对：远端无 `fix/QA-Entrust-Coverage-MOD490-492-Weights-r1` 或其他 490/492 fix 分支，`qa/工作中/` 下无 490/492 记录，无对应修复 PR（仅开发候选 #2489、#2494，不叠加）。
- 线程与会话：fix-05（「修复验收返修(五)」）· 会话 session_011mv65cFJFBmfKzLksshiPu
- 认领时间：2026-12-23T09:58Z
- 基线：[#1838](https://github.com/oZlUche/packsoudc/pull/1838) `collab/mod-10-settle-r1` 最新头 `32052fc551aec37135c5f075f4ffaf86076a74be` → 分支 `fix/QA-Entrust-Coverage-MOD490-492-Weights-r1` → PR 目标 `collab/mod-10-settle-r1`（勿合并）
- 写入范围：仅 `core/authoring/content_importer.gd` 掉落规则 `treasure_weights`、`bounty_weights.*` 键的规范十进制校验，及专项测试、证据、本记录、简报。不自动并权、不改正式配置、不带开发模块，保持 MOD-418 行为。
- 下次交接点：交 PR 给检验线独立复测。
- 2026-12-23 交件：代码 `681767643`；[简报](../../../推进/2026-12-23-claude-QA-Entrust-Coverage-MOD490-492-Weights.md)；专项 49 项（修前 13 失败）；全量截断前 0 失败 + 余下 29 套件 2897 项通过；等检验线独立复测。
