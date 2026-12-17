# QA-Loan-Ten-Checks B r1 · fix-04 · L1-18 概率说明格式

- 单：[QA-Loan-Ten-Checks B](../qa/未解决区/QA-Loan-Ten-Checks.md)
- 分支：`fix/QA-Loan-Ten-Checks-B-r1`（基线 L1-18 `891609149`，认领 `cd77e124d`）→ PR 目标 `collab/p07-l1-18-andreus-ten-r1`，**勿合并**
- 只改 `tests/run/test_p07_andreus_ten.gd` 第 344 行说明：85%、70%、20% 写成 `%%`，数值断言 `[85, 70, 20]` 与上限、超重起两个参数不变。

## 自测

修前日志两条 unsupported format character、test.sh 退出 1；修后 101 项通过、格式错误 0、退出 0。见 [runs.txt](../../reports/testing/evidence/2026-12-17-qa-loan-ten-checks-b/runs.txt)。写档问题属 QA-Action-Ledger，不在本单。
