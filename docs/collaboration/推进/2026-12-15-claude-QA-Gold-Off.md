# QA-Gold-Off 补测 · Claude

2026-12-15 · [检验单](../qa/未解决区/QA-Gold-Off.md) · 来源 [#1367 评论](https://github.com/oZlUche/packsoudc/pull/1367#issuecomment-7722764122)（执行单第 3 条，迁移证据缺口，不是玩家缺陷）· 分支 `collab/p05-3-gold`（[#1367](https://github.com/oZlUche/packsoudc/pull/1367)，勿合并）· 测试提交 `ca8a0cb08` + `32535cff4`，被测代码未改 · **待排查 Codex 复测**

## 缺口

`2e144f48b` 改写 `tests/run/test_p05_gold.gd` 的 `run_off`：只关金档开关、保留名单，走 `craft.tier_off`。原 `ae7416a2b` 里 `test_p05_gold_prep.run_config` 的旧负例「金档关、名单空 `[false, []]` → `craft.not_listed`」没有迁过来。

## 补了什么

`run_off` 一字不动，另加 `run_off_legacy`：

- 规则 = 实际 `craft_rules` 副本，`tiers.4 = {on: false, gate: "extracted", recipes: []}`，`real_only` 去掉 `smith_grand_magus_staff`。
- 断言：`tier_row(4)` 是 `[false, []]`；科技、铺级、带出都齐时 `why_closed(grand)` 是 `craft.not_listed`；`real_keys(grand)` 是 `[]`；尘制、真料、混料三种 `craft` 都返回 null，金、尘、仓库账（`C._state`）零变化，仓库逐件（编号、定义、数量、锁）不变；带出资格还在。
- 恢复实际配置（冷读 `craft_rules.json`）后 `why_closed` 为 `""`，`real_keys(grand)` 回到 `["slot:1"]`（原 `run_differences` 的旧值为空、未随旧配置迁移，这里一并显式核对）。

## 自测

| 命令 | 结果 |
|---|---|
| `-- /test_p05_gold.gd` | 176 项全过 |
| 改坏：不注入「金档关、名单空」 | 7 项失败（名单、不在名单、三种做出、两项零变化），对照有效 |
| `bash tools/test.sh --full` | 62577 项断言 / 457 套件全过，SCRIPT ERROR 0，EXIT 0（在合入 924413a0e 后的 `32535cff4` 上） |
| `bash tools/warnings.sh` | 共 0 条，EXIT 0 |

## 未测

- 真人和实机：待统一验证。
