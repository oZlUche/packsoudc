# QA-Star-Reroll · 改星重放第 6 步检查漏洞（修复线）

- 记录：[QA-Star-Reroll](../qa/未解决区/QA-Star-Reroll.md)「重放汇总漏记第 6 步格式错误」。
- 可测：`3f7141591`。
- 分支：`fix/QA-Star-Reroll-Replay`，从 `collab/p07-l2-07-star-reroll-r1` 的 `3f210f26f` 切出，PR 回该分支（不合并）。演练窗和演练规则都没动，只改重放工具 `tools/p07/p07_star_reroll.gd`。
- 证据：[evidence/2026-12-16-qa-star-reroll-replay/](evidence/2026-12-16-qa-star-reroll-replay/)。

## 原因

第 6 步（battle_only）的期望写成 `W.tx("no_target") % W.why_text(...)`，但 no_target 这句没有占位符。

- 运行时报「String formatting error」，表达式退回原句「这张图上现在没有能改的点」。
- 窗口实际显示的是整句「现在不能改星：这张图上现在没有能改的点」（`skill_off` 加原因），原句是它的一段，所以子串检查照样通过。
- 工具的汇总只数 `_expect` 的不符，看不到引擎报的错，所以写「24 步 0 不符」，与日志不一致。

## 改动

1. **第 6 步核实际整句。** `skill_why()` 必须是 `W_NO_TARGET`，左栏要有 `skill_off % why_text(W_NO_TARGET)` 这整句，而且没有任何可改的点。
2. **汇总与日志一致。** 重放时挂一个 `Logger`（内部类 `ErrorTap`），记下引擎报的错误（脚本错误和引擎 ERROR 行，警告不算）。
   - 哪一步之后多了错误，就记一条「这一步记到了错误」的不符，并写出那条错误。
   - 收尾时再查一次步与步之间的错误，然后卸下 Logger。
3. 工具里其余 `tx(...) %` 已逐条比过占位符，只有这一处没有。

## 结果

| 情况 | 结果 |
|---|---|
| 中英 × 小中大六组 `--replay` | 都是 24 步 0 不符、EXIT 0，日志里没有 ERROR（[six-groups.txt](evidence/2026-12-16-qa-star-reroll-replay/six-groups.txt)） |
| `check_scripts` | EXIT 0 |
| 告警 | 只剩 bake.gd 3 条（[warnings.txt](evidence/2026-12-16-qa-star-reroll-replay/warnings.txt)） |

记录里另提的演练脚本第 539、548 行变量重名（markers、exp），二线在当前头上已改成 `marks`、`gained`。告警扫描里也没有了，本单不用动。

变异（每个只改一处，跑完还原，[mutations.txt](evidence/2026-12-16-qa-star-reroll-replay/mutations.txt)）：

| 变异 | 改了什么 | 结果 |
|---|---|---|
| old_check_format | 第 6 步退回原写法 | FAIL 1：「battle_only 记到错误：String formatting error」 |
| wrong_text | 窗口写成另一个原因 | FAIL 1：第 6 步 |
| empty_text | 原因写空 | FAIL 1：第 6 步 |
| no_line | 不写这一句 | FAIL 1：第 6 步 |
| extra_points | 不能改星时也列出可改的点 | FAIL 4：第 6 步、只剩特殊点、只可改 1/5/6、1 本章锁定 |

截图版（`--shot`）走同一段检查，本单没有重拍。

## r2 · 检验线退回：整句检查漏判前后多字（fix-03 接手）

- 退回：[QA-Star-Reroll](../qa/未解决区/QA-Star-Reroll.md)「检验线复测，重放整句检查退回」。fix-01 在 [#1588 评论 7770770471](https://github.com/oZlUche/packsoudc/pull/1588#issuecomment-7770770471) 交班，fix-03 接手，认领记录 [qa/工作中/fix-03/QA-Star-Reroll-Replay-r2.md](../qa/工作中/fix-03/QA-Star-Reroll-Replay-r2.md)。
- 可测：`e0d837284`（只改 `tools/p07/p07_star_reroll.gd`）。

**原因**　第 6 步用 `_lists` 在整个左栏拼起来的文字里找子串。正确的整句只要还在，前面或后面多几个字（检验线在句尾加「（仍可选择 1 个地点）」）都照样找得到，报 0 不符。

**改动**　新增 `_line_is(head, whole)`：左栏逐行取含「现在不能改星：」（`skill_off` 去掉 `%s` 的前半）的行，必须正好一行，且整行等于 `skill_off % why_text(W_NO_TARGET)`。其余期望（`skill_why()`、`slice_ruins.json`、没有可改的点）不变。

**结果**

| 情况 | 结果 |
|---|---|
| 中英 × 小中大六组 `--replay` | 都是 24 步 0 不符、EXIT 0，没有 ERROR（[six-groups-r2.txt](evidence/2026-12-16-qa-star-reroll-replay/six-groups-r2.txt)） |
| 复现：旧检查 + 句尾多字 | EXIT 0、0 不符（即检验线退回的漏判） |
| 变异（[mutate_r2.py](evidence/2026-12-16-qa-star-reroll-replay/mutate_r2.py)、[mutations_r2.txt](evidence/2026-12-16-qa-star-reroll-replay/mutations_r2.txt)） | 后缀多字、前缀多字、同句两行、错句、空句、缺句各 FAIL 1（第 6 步），多列可改点 FAIL 4；均 EXIT 1 |
| 告警 | 只剩基线已有的 bake.gd 3 条（[warnings-r2.txt](evidence/2026-12-16-qa-star-reroll-replay/warnings-r2.txt)；本地把等收集器的 3 秒放宽到 25 秒，脚本未改） |

引擎错误按步记不符（r1 的 ErrorTap）保留未动。截图版 `--shot` 走同一段检查，未重拍。键盘焦点在 #1597，与本单无关。
