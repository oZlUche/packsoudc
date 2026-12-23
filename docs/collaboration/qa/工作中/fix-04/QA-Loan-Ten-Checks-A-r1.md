# QA-Loan-Ten-Checks · A · L2-18 预览前后比较 · r1 · fix-04

- 任务：[QA-Loan-Ten-Checks A](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Loan-Ten-Checks.md)：布局测试把预览后的对象与自身比较，误写检不出。
- 线程：fix-04（修复线四）· 认领 2026-12-17T01:00Z
- 基线：L2-18 `cc918737e` → 唯一分支 `fix/QA-Loan-Ten-Checks-A-r1` → PR 目标 `collab/p07-l2-18-loan-layout-r1`（勿合并）
- 写入范围：`tests/run/test_p07_loan_layout.gd` 预览断言与本单证据。不动游戏代码。
- 状态：已交付待复测。简报 推进/2026-12-17-claude-QA-Loan-Ten-Checks-A.md。
- 下一交接点：调用前存不共享引用的快照；成功与无空位拒绝都核布局、内容、借用身份、撤销历史不变；隔离负例证明误写会被检出。
