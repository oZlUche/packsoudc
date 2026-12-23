# QA-Blue-Exit · 无头测试退出清理日志

**已分类，非阻塞，保留原转交链接。** [同套件复测](../../../reports/testing/2026-12-14-qa-recheck.md)中父版与蓝档均为 14380 个 ObjectDB 实例、3946 个资源，PagedAllocator 与 RID 日志一致。归为既有退出清理现象。蓝档专属用例额外对象的生命周期未逐一定位，未确认新增泄漏。未扩大过滤。

## 原交接

在 `a19bb9798` 的独立副本隔离 HOME 与 TMPDIR，以 Godot 4.7.1 运行 `bash tools/test.sh --focus test_p05_blue`。448 项通过，退出 0。退出出现 ObjectDB 14417、仍使用的资源 3979、PagedAllocator 和 RID 清理日志。调用重复结算的警告为预期负例，单独处理。

请在相邻验证时与父版 `59b526cad` 的相同可用用例对照，辨别既有退出噪声与新增未释放对象。若需修复由 Claude 在此交接，禁止靠扩大过滤范围消除提示。无需为这条观察暂停蓝档。
