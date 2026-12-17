# QA-Entrust-Coverage · MOD-35 预查回看写入 r1 修复简报（fix-05）

2026-12-17 · [原单 #chaos-risk-soup-tray](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#chaos-risk-soup-tray)「预查 #1864 回看写入」· 依据 [MOD-22 裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#action-appraiser-ledger) · 修复区统筹分派 · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-mod35-look-r1.md) · 分支 `fix/QA-Entrust-Coverage-mod35-look-r1` → PR 目标 `collab/mod-35-search-risk-r1`（[#1864](https://github.com/oZlUche/packsoudc/pull/1864)，勿合并）

## 1. 原因

`Mod35Risk.check` 在预查资格（`gate.check = false`）关着时只拦新预查；同一件、所选槽都看过的回看被当成「不是新预查」放行到原服务 `P07AppraiserCheckPractice.check`。原服务会在 `record.checks` 追加一行、在 `acts` 记一条，还会先经 `_gate` 关掉挂着的鉴定拒绝。所以资格关了，回看仍然写记录。旧用例 `run_gate` 把「回看照原」当成功断言。另外第 46 行 `"10% 的…" % k` 里 `% ` 被当成格式符，基线跑这条会报格式错误。

## 2. 修法

- `core/run/mod_35/mod35_risk.gd`
  - `check`：资格关着一律在原服务之前回 `check_off`，新查与写入式回看相同；不进 `p.check`，所以 record、acts、余次、修正、鉴定随机流和挂着的拒绝都不动。资格开着照原。
  - `check_look`：资格关着时，回看（原服务判为 again 且可看）原样给出已有结果，标 `read_only: true`、`cost 0`，供只读显示；其余回 `check_off`。资格开着 `read_only: false`。只关风险修正时预查照常，p4 读 0 照旧。
- `tests/run/test_mod_35_search_risk.gd`
  - 第 46 行改 `10%%`。
  - `run_gate` 改掉把回看写入当成功的预期：新查、回看确认都拒，回看预览只读且行内容与原服务一致，record/acts/余次逐字不变，已查一件照算修正；资格开着回看照原。
  - 新 `run_gate_cases`：同件同槽（只读）、同件另一槽、含未看过的槽、同名另一把剑（都拒）；换章后上一章的槽（只读）与新件（拒）；两轮存读后再试（同样结果）；与从没试过的对照演练逐字一致，再鉴定一次的结果与记录也一致（随机流不动）。
- 代码与用例 `d62bd8fae`。

## 3. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-17-qa-mod35-look/tests.txt)：定向 67 项通过；反向 M1（还原 #1864 写法）17 条、M2（去掉只读显示）4 条、M3（回看放行到原服务）10 条失败；`--full` 62917 项 / 447 套件全过，SCRIPT ERROR 0。EXIT 1 只因静态警告闸 3 条，全在基线 `tools/field_kit/bake.gd`（本单没碰，main 已修）。

## 4. 交接

- 本单只改 `Mod35Risk.check_look/check` 和对应测试；窗口里区分「已关闭」与「次数用尽」的双语文字按裁定由一线接入时补。
- 接收人：检验线独立复测。
