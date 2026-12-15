# QA-Purple-B10 退回返修 · Claude

2026-12-15 · [检验单](../qa/未解决区/QA-Purple-B10.md) · 退回版本 `d8e1695f8` · 分支 `collab/p05-3-purple`（[#1354](https://github.com/oZlUche/packsoudc/pull/1354)）· 测试提交 `7f8fd4191`，被测代码未改 · **待排查 Codex 复测**

## 原因

上一版 `d9319fb57` 把 `t.check(true, …)` 改成了 `if up.is_empty(): t.eq(up, [], …)`：先看实际结果没有增加，才断言没有增加，只要进了这个分支就必然通过，仍然是恒真断言。

## 改了什么（只改 `tests/run/test_p05_purple_batch.gd` 的 B10）

- 新增 `_sides(book)`：给一份账（金、尘、各实物）算出增加和减少的资源名。
- 先用手算账本 `expect`（工钱、手算尘补、手算卖价或炼得，不读实际结果）推出这一圈该增、该减的资源，再断言实际账本的增加项、减少项与手算推出的一致。手算说不该增加的资源，实际一旦增加就失败。
- 反向兑换改用手算账本判断分支和取数（手算推出恰好一种货币增加时才走）。手算推出不止一种增加时直接失败。
- 保留：第 507 行整圈逐账对照 `t.eq(d, expect)`、「至少一种资源减少」、反向兑换、`test_runner_health` 静态审计。

## 改坏验证（[原始输出](../../reports/testing/evidence/2026-12-14-purple-b10/mutation_extra_dust.txt)）

临时把 `core/meta/alchemy.gd:230` 改成炼化多给 300 尘（跑完已还原，未提交）。`test_p05_purple_batch` 有 8 项失败，其中包括两条混料真炼圈的「实际增加的资源 = 手算推出的 []」（实际为 `["dust"]`）。意外增项会被新断言拦下，不只靠逐账对照。

## 自测

| 命令 | 结果 |
|---|---|
| `-- /test_p05_purple_batch` | 244 项全过（原 232） |
| `-- /test_runner_health` | 13 项全过 |
| `bash tools/test.sh --full` | 62486 项断言 / 457 套件全过，SCRIPT ERROR 0，EXIT 0 |
| `bash tools/warnings.sh` | 共 0 条，EXIT 0 |

## 未测

- 真人和实机：待统一验证。
