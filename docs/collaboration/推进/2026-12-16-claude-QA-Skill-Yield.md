# QA-Skill-Yield · 让手演练窗选中签可读、焦点可见（修复线）

- 记录：[QA-Skill-Yield](../qa/未解决区/QA-Skill-Yield.md)。
- 分支：`fix/QA-Skill-Yield`，从 `collab/p07-l2-06-skill-yield-r1` 的 `a5af1619e` 切出，PR 回该分支（不合并）。
- 可测：`e1cdd8f9e`。
- 证据：[evidence/2026-12-16-qa-skill-yield/](evidence/2026-12-16-qa-skill-yield/)。
- 未选中签末尾掉字是共用控件的问题，已在 [#1572](https://github.com/oZlUche/packsoudc/pull/1572) 修，本分支照记录要求不重复修。

## 原因

演练窗左栏的签都用石片签（`StoneChip`）。选中态的底是深石色，字色却仍是默认深字，所以组别、样本、摆放、让手方向和牌的当前选择都是深底深字。

签也拿不到键盘焦点，所以分不出哪个是当前选择、哪个是键盘焦点。

这与压怒窗、探头窗、接枝窗是同一个问题。

## 改动

只改这一窗，做法同 QA-Faithless-Scout、QA-Brute-Delay、QA-Nature-Graft。

1. **`_chip`（记录指的 L620）**：选中签用 `INK` 浅字（`set_state_ink("on", INK)`），签能拿焦点，拿着时画金框（`focus_ring(GOLD)`）。未选、悬停、不可用的颜色照旧。
2. **`StoneChip.focus_ring`**：加 `focus_ring` / `has_focus_ring`，金框先画、字后画。与 #1558、#1571、#1574 是同一段，合流时不会冲突。
3. **`chips()`**：列出左栏当前的签，键名前缀如下：
   - `g` 组
   - `s` 样本
   - `o` 摆放
   - `p` 让手方
   - `c` 牌
4. **`_refresh`**：左栏重建前记下有焦点的签，重建后还给同一个签。换样本、摆放、让手方或牌以后，焦点不会丢。
5. **重放工具 `_press`**：点签前先给焦点，截图里看得到金框。

不改费用、断连、顺序或发现规则，右栏结果不动。

## 测试

**新测 `tests/ui/test_qa_skill_yield_chip_ui.gd`（33 条）**，中英 × 小大号，检查：

- 选中的组、样本、摆放、让手方、牌，五个签都是浅字；未选、悬停、不可用照旧。
- 15 个签都能拿焦点，拿着画金框。
- 换样本、摆放、让手方、牌之后，新签选中、浅字，焦点还在它上面。
- 别处的石片签不变。

| 情况 | 结果 |
|---|---|
| 含 skill_yield 的 3 个套件 | 748 项全过；`test_stone_chips` 52 项全过（[suites.txt](evidence/2026-12-16-qa-skill-yield/suites.txt)） |
| `check_scripts` | EXIT 0（[check_scripts.txt](evidence/2026-12-16-qa-skill-yield/check_scripts.txt)） |
| 告警 | 只剩 `tools/field_kit/bake.gd` 3 条基线（#1364）（[warnings.txt](evidence/2026-12-16-qa-skill-yield/warnings.txt)） |
| 重放 | 中英大号、中文小号都是 22 步 0 不符，EXIT 0（[replay-zh-large.txt](evidence/2026-12-16-qa-skill-yield/replay-zh-large.txt)、[replay-en-large.txt](evidence/2026-12-16-qa-skill-yield/replay-en-large.txt)、[replay-zh-small.txt](evidence/2026-12-16-qa-skill-yield/replay-zh-small.txt)）。退出时的 ObjectDB / 资源告警行已滤掉，按记录由检验线核 |
| 截图（960 宽） | 记录点名的帧：中文大号 02 / 14 / 18 / 19，英文大号 02 / 19，中文小号 02 / 14。选中签是深底浅字，焦点签有金框，相邻未选中签照旧 |

变异（每个只改一处，跑完还原）：

| 变异 | 改了什么 | 失败 |
|---|---|---|
| no_ink | 选中签不换浅字（回到修复前） | 8 / 748 |
| no_ring | 签不开焦点金框 | 20 / 748 |
| no_focus_keep | 重建后不还焦点 | 16 / 748 |

## 未做（留检验线）

- 按实际组合 SHA 核中英三档（中号没截）、多次切换与滚动，以及结果随换项清空。
- 退出日志按 QA-Earth-Preview 的方法对照。
- 本分支不含 #1572，未选中签在某些字号下仍会掉末尾字，合流 #1572 后消失。
- 没跑快速档全量；没加变更记录行。
