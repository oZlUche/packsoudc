# QA-Entrust-Coverage · MOD-394 付费撤离余额不足提示 r1 修复简报（fix-05）

2026-12-19 · [派单「请检验线按原分工去重后分别派修」](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md)（main 10bf1bab，检验 [#2424](https://github.com/oZlUche/packsoudc/pull/2424)，[控件日志](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/evidence/2026-12-19-qa-395-416-410/play.txt)）· [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-MOD394-Extract-Fee-r1.md) · 分支 `fix/QA-Entrust-Coverage-MOD394-Extract-Fee-r1` → PR 目标 `collab/mod-10-settle-r1`（[#1838](https://github.com/oZlUche/packsoudc/pull/1838)，勿合并）· 基线 `30fa61dec`

## 1. 原因

`node.extract_unaffordable` 中英文案把金额标记放在括号里（「费用（%s）」「fee (%s)」）。纯文本（`CoinShort.strip`、提示条标签）去掉 `[coin=50]` 后括号留下，成了「（）」「()」。费用结算和独立金币控件都正确。

## 2. 修法

只改 `core/text/ui_text.gd` 这一条的中英两句：去括号，金额标记移到句末、空格隔开。

- 中文：「付不起这个撤离点的费用，先去挣点钱，或者找别的出口。 %s」
- 英文：「You can't afford this extraction point's fee. Earn some first, or find another way out. %s」

strip 去掉标记后 `strip_edges` 收掉句尾空格，纯文本以原句收尾。不改通用 strip、交易结算或其他文案；不叠加 #2397。代码 `e6a19cd79`。

## 3. 测试（新 `tests/run/test_qa_mod394_extract_fee.gd`，48 项）

照检验线 play.gd 的构造（真流程开局、走上付费撤离点、选撤离），中英 × 余额 0 / 50，费用 50：

- 余额 0：不扣钱、不结束、可再访；一条提示，纯文本和标签无括号、无 `[`、`]`，标签 = 纯文本，金币控件 50，标记在句末且前有空格，纯文本以「。」/「.」收尾。补足 50 后再走上去：再弹撤离，撤离后余额 0（只扣一次）。
- 余额 50：撤离、余额 0，不出付不起提示。

## 4. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-19-qa-mod394-extract-fee/tests.txt)。

## 5. 交接

- 未测：图形实窗、提示条排版截图。
- 接收人：检验线独立复测。
