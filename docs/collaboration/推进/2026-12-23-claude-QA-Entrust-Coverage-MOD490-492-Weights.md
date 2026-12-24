# QA-Entrust-Coverage · MOD-490、492 掉落权重键规范十进制 r1 修复简报（fix-05）

2026-12-23 · [派单：12 月 19 日 · 检验线回报与两项 P2 指定分工（原 fix-03，改派 fix-05）](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md) · [原反例 1838.txt weights 段](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/evidence/2026-12-19-qa-494-events/1838.txt) · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-MOD490-492-Weights-r1.md) · 分支 `fix/QA-Entrust-Coverage-MOD490-492-Weights-r1` → PR 目标 `collab/mod-10-settle-r1`（[#1838](https://github.com/oZlUche/packsoudc/pull/1838)，勿合并）· 基线 `32052fc55`

## 1. 原因

`ContentImporter` 校验掉落规则 `treasure_weights` 与 `bounty_weights.*` 的键只用 `is_valid_int()`，`04`、`03`、`+4` 都放行。运行时 `DropRule.treasure_weight` / `bounty_weight` 按 `str(档位)` 查键，非规范写法查不到：单独 `04` 时档位列表有 4 但权重 0，额外奖励池为空并报错；`3` 与 `03` 并存时 `03` 那份权重悄悄失效（原反例读回 `[3, 3, 4]` 档、权重 1/2）。

## 2. 修法

只改 `core/authoring/content_importer.gd`：新增 `_canon_rarity_key(text)`（`is_valid_int()` 且 `str(int(text)) == text`）。两类权重键在原有检查（非负整数 / 0～4 档）通过后，非规范写法报错，路径指到 `treasure_weights` 或 `bounty_weights.<点类>`，消息带原键与规范写法。原档位范围、正权重检查不变。导入本就全有或全无（`tools/import_content.gd` 任何错误不产出资产），不并权、不写部分资产，不改正式配置，不带开发候选 #2489、#2494。代码 `681767643`。

## 3. 测试（新 `tests/loot/test_qa_mod490_492_weights.gd`，49 项）

- 拒绝：`{"04": 7}`、`{"3": 1, "03": 9, "4": 2}`、`{"+4": 7}` 分别放进珍宝表与精英额外奖励表，各自导入失败，错误只指到该表、带键与出处文件；3 与 03 并存只报 03 一条。原有拒绝（额外奖励 5 档、非数字键、零权重）照旧。
- 规范：`{"4": 7}`、`{"3": 10, "4": 2}` 导入通过，存盘读回权重相符，读回前后固定种子（30 个）珍宝档位与额外奖励稀有度一致，额外奖励池不空。
- 三张正式表（standard、prologue、slice_ruins）副本：导入通过，读回权重 = 正式资产，固定种子结果 = 正式资产。

## 4. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-23-qa-mod490-492-weights/tests.txt)。

## 5. 交接

- 未测：编辑器应用（tools/editor_app）保存路径（不经本校验的另一入口，若有）；正式工作簿未写回。
- 接收人：检验线独立复测。
