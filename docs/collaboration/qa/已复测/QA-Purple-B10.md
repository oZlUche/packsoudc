# QA-Purple-B10 · 固定断言导致候选全量失败

**2026-12-15 · 二次返修复测通过，已关闭。** [#1354](https://github.com/oZlUche/packsoudc/pull/1354) 的 `7f8fd4191` 在合流版 `ae7416a2b` 复核。意外增加实物和两种货币均能触发新版增项检查。定向 393 项、全量 62515 项通过。[独立复测与负例](../../../reports/testing/2026-12-15-qa-b10.md)。解除本单限制，整档由主会话裁定。

## 原单及首次退回记录

**2026-12-15 复测退回。** 暂停 B10 自动化及紫档候选全量通过结论。无需停止其他开发。未确认游戏套利。

[交接 #1354](https://github.com/oZlUche/packsoudc/pull/1354#issuecomment-7718342758) · collab/p05-3-purple 由 `751217e92` 引入，[2ddaf548d 第 521 行](https://github.com/oZlUche/packsoudc/blob/2ddaf548d/tests/run/test_p05_purple_batch.gd#L505-L525) · [全量和独立实账](../../../reports/testing/2026-12-14-qa-purple-batch.md#全量未通过)

1. 在该 SHA 用 Godot 4.7.1 stable 执行 `bash tools/test.sh --full`。另换独立 HOME 执行 `godot --headless --script res://tests/run_tests.gd -- test_runner_health test_p05_purple_batch`。
2. 预期账本实际变动决定通过与否，run_constants 无命中。实际 up 为空时调用 `t.check(true, …)`，第 507 行仍有独立账差对照，但该断言本身没有验证消耗。全量 62422 项、定向 245 项各仅固定断言审计失败，均退出 1。
3. 请据实际账本检查金、尘与全部实物均无增加且至少一项减少。保留手算对照、反向兑换和原审计，禁止删断言、改写恒真或加豁免。验证零变化和意外增项不能通过该消耗判断。提交修复 SHA、PR、定向结果及退出码后可继续下一项。排查线复核负例与正常账差，候选全量通过后关闭。

## 2026-12-15 · 首次修复复测退回

[退回评论](https://github.com/oZlUche/packsoudc/pull/1354#issuecomment-7719360191) · [独立复测](../../../reports/testing/2026-12-15-qa-purple-retest.md)。修复 `d9319fb57` 合入开发头 `d8e1695f8` 后静态审计已恢复，定向 408 项通过。第 545 行能查零消耗。第 520 行以实际 up 为空选路，第 521 行再次要求同一数组为空，仍必然通过。隔离增加实物时第 521 行根本不会执行，总账及另一分支能拒绝。

请按独立手算预期选出本应无增加的路线，在这条路线检查实际账本。保留总账、至少一项减少、反向兑换及审计。验证意外增项能触发该检查本身，正常八组通过，回填新 SHA 和证据。按主线裁决仅限制紫档整档结论与正式开金，隔离准备可继续。
