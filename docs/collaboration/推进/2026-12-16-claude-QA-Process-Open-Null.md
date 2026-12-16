# QA-Process-Coverage · 回退开关显式空值

2026-12-16 · fix-01 · [原单「接 P05-7 最终候选」](../qa/未解决区/QA-Process-Coverage.md) 第 3 条 · [主线回退核验](../../reports/testing/2026-12-16-p05-7-rollback-core.md) · 候选 [#1601](https://github.com/oZlUche/packsoudc/pull/1601) `af934a247`

**修复 PR 进候选分支 `fix/p05-7-final-r1`，候选本身没动。** 何时并入、是否换候选 SHA 由 Codex 定。代码 `c81e8bca7`。

## 原因

`ItemAffixes.process_open` 和 `process_open_problems` 都用 `get("process_open", null)` 判断有没有写。JSON 里显式写 `"process_open": null` 时，取到的也是 null，于是和省略一样按三项全开，导入也不报错。用例在旧代码上复现，见证据。

## 改法

只按键在不在判断缺省：

| 规则表里 | 读规则 | 导入 |
|---|---|---|
| 没有这个键 | 三项全开（旧配置照旧） | 通过 |
| 显式空值 | 三项按关 | 报一条，点名 `process_open` |
| 非表 | 三项按关（原样） | 报一条（原样） |
| 子项空值或非真假 | 那一项按关（原样） | 报一条（原样，补用例） |
| 未知子项 | 不影响三项（原样） | 报一条（原样） |

只改 `core/inventory/item_affixes.gd` 这两个函数。现行 `affix_rules.json` 写明三项全开，读法不变。

## 自测

| 运行 | 结果 |
|---|---|
| `-- /test_p05_rollback.gd`，旧代码 + 新用例 | 3 / 30 失败（显式空值的读规则、导入、从文本读） |
| `-- p05_rollback`，修后 | 2 套件 39 项 EXIT 0 |
| `-- p05 p04_rules`，修后 | 32 套件 5011 项 EXIT 0，SCRIPT ERROR 0 |
| 静态告警 | 1426 个脚本，共 0 条 |

新增用例在 `tests/run/test_p05_rollback.gd` 的 `run_switch`：显式空值、子项空值，以及从 JSON 文本读，分开省略与显式空值，各走一遍导入校验和读规则。

证据：[evidence/2026-12-16-qa-process-open-null/](evidence/2026-12-16-qa-process-open-null/)。没有跑全量，并入候选时由候选全量覆盖。

## 影响

只影响 `process_open` 写成空值这一种配置。若并入候选，受影响的证据只有回退开关的配置部分：`test_p05_rollback` 和主线回退核验的「显式空值」一行。其余 B1～B12 证据不受影响。
