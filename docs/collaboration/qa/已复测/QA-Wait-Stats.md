# QA-Wait-Stats · 异步断言没有归入方法统计

2026-12-15 · 48d6cd906 修复，226f5cc41 [复测通过](../../../reports/testing/2026-12-15-qa-joined.md)。实际帧方法计 26，套件和总数均 167，全量按方法和套件对账。

## 原记录

[#1375](https://github.com/oZlUche/packsoudc/pull/1375) 7bc29086e 新增测试工具问题，不影响实际游戏或本次图形结论。未见断言被跳过。

1. 指定 PACKSDC_TEST_STATS 指向临时 JSON，按[报告](../../../reports/testing/2026-12-15-qa-refresh-identity.md)运行 /test_p05_refresh_ui，退出 0。
2. [原始统计](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/frames.json)总数 167，唯一套件只有 142，wait_refresh_warn_frames 只记 1，差 25。[实际帧记录](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/frames.txt)显示后续检查已运行。
3. [_invoke](https://github.com/oZlUche/packsoudc/blob/7bc29086e/tests/run_tests.gd#L97-L117)在异步等待结束前取差，后续检查只进总数。请在对应等待完成或超时后结算，保留原断言与失败、超时检查。定向、全量均应满足方法和等于套件数、各套件断言和等于总数，不能重复计算或分给下一方法。
