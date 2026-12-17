# QA-Loan-Ten-Checks A r1 · fix-04 · L2-18 预览前后比较

- 单：[QA-Loan-Ten-Checks A](../qa/未解决区/QA-Loan-Ten-Checks.md)
- 分支：`fix/QA-Loan-Ten-Checks-A-r1`（基线 L2-18 `cc918737e`，认领 `967c62103`）→ PR 目标 `collab/p07-l2-18-loan-layout-r1`，**勿合并**
- 只改测试 `tests/run/test_p07_loan_layout.gd`，游戏代码未动

## 改动

- 原第 173 行 `core_of(salve) == core_of(salve)` 改为调用前 `_snap`（`duplicate(true)`，不共享引用）、调用后 `_diff`。
- 新 `run_preview_untouched`：成功预览与无空位拒绝预览（`no_room`，stuck 非空）都核 bags / off / items / own / hist / mask / size 等全部字段不变（布局、内容、借用身份、撤销历史）；隔离负例在快照副本上模拟挪包、挪物、改借用标签、加撤销步，四类各被比出；旧自比写法对同一误写恒真。

## 自测

- `bash tools/test.sh test_p07_loan_layout` 3 套件 1274 项通过，SCRIPT ERROR 0、非预期 ERROR 0。
- 游戏代码临时变异 2/2 被新测试检出，旧测试对 m_hist 仍全过：[mutations.txt](../../reports/testing/evidence/2026-12-17-qa-loan-ten-checks-a/mutations.txt)。
- 未跑 `--full`（只改一份测试）。内容检查「财」字集缺字为分支既有。
