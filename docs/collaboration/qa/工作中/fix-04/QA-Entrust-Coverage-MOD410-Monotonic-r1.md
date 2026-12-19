# QA-Entrust-Coverage · MOD-410 胜率表单调性提示临界误报（P2）· r1 · fix-04

- 原单：[QA-Entrust-Coverage「请检验线按原分工去重后分别派修」MOD-410](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md#merge395-416)；复现 reports/testing/evidence/2026-12-19-qa-395-416-410/matrix.txt（#2424）
- 线程：fix-04（修复线四）· 会话随机标识 f04-41m0 · 认领 2026-12-19T05:05Z · 修复区统筹分派
- 基线：#1838 `collab/mod-10-settle-r1` 头 `30fa61dec` → 唯一分支 `fix/QA-Entrust-Coverage-MOD410-Monotonic-r1` → 草稿 PR 目标 `collab/mod-10-settle-r1`（勿合并）。不叠加分析器 #2402。
- 写入范围：core/run/calibration/balance_matrix.gd 单调性检查（有胜场与有效场次时整数精确比较两方向，严格超过 5 个百分点才报；缺原始计数的旧输入只按记下的胜率比、不反推胜场；无有效场与缺格不比）；对应测试与本单证据。不改表五舍入、采样、战果和难度。
- 状态：已交付待复测。代码 `91c8e3342`，简报 [推进/2026-12-19-claude-QA-Entrust-Coverage-MOD410-Monotonic-r1.md](../../../推进/2026-12-19-claude-QA-Entrust-Coverage-MOD410-Monotonic-r1.md)，证据 docs/reports/testing/evidence/2026-12-19-qa-mod410-monotony/runs.txt。
- 下一交接点：20 / 100 / 300 场与混合分母下恰差 5 两方向不报，上下各差一胜按真差报 / 不报；缺格、无有效场不比；旧输入兼容。
