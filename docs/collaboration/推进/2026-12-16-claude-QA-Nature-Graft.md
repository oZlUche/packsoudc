# QA-Nature-Graft · 完全免疫不吞新生、演练窗选中态（修复线）

- 记录：[QA-Nature-Graft](../qa/未解决区/QA-Nature-Graft.md) 第 2、3 条与 12 月 16 日「完全免疫计数与未选中按钮」一节；裁定：[acceptance.md 接枝八问](acceptance.md#hide-graft) 第 4、5 条。
- 分支：`fix/QA-Nature-Graft`，从 `collab/p07-l2-05-nature-graft-r1` 的 `b0aa5759f` 切出，PR 回该分支（不合并）。
- 可测：`47ce52e27`。代码就在这一提交里；`fe143627c` 是 [#1572](https://github.com/oZlUche/packsoudc/pull/1572) 石签掉字修复 `c9129f3f8` 的同一提交（cherry-pick）。
- 证据：[evidence/2026-12-16-qa-nature-graft/](evidence/2026-12-16-qa-nature-graft/)。
- 第 1 条（持续回复从开战补算）不在本分支：已由 [#1568](https://github.com/oZlUche/packsoudc/pull/1568) 在 main 修，演练里 a1 持续回复仍显示 15，合流 #1568 后变 10。

## 原因

1. **完全免疫照样转。** 接枝前只看对手在不在场、死没死（`_look`），不看免疫。对手不吃【枯萎】时，新生照样砍一半，转出的 5 层走自然规则的 `_gain_wither`：
   - 显示被免疫挡住，落 0；
   - 自然规则内部的枯萎点、层数、记点照加；
   - 凋零照扣对手生命上限，收割量也跟着涨；
   - 这一战的机会被用掉，收尾写「没落下」。

   这违反第 5 条：确定完全免疫时不给额外枯萎点、层数、记点、凋零或收割，不耗机会，保留原新生。
2. **选中签深字深底。** 演练窗用的石片签选中态是深底，字色仍是默认深字。这与压怒窗、探头窗同一个问题。
3. **未选中签掉末尾的字。** 「只缺 1」只见「只缺」。原因与修法见 #1572：宽按粗体量，平时用常规体画却限宽到粗体宽。

## 改动

1. `P07NatureGraft.immune_to_wither(foe)`：判断对手是否完全不吃【枯萎】，判法和上状态时一样（免疫名单或同元素之躯）。
2. `P07NatureGraftEffect._look`：对手在场但完全免疫时，这一笔不转，新生原样留下，机会不耗。
   - 同一原因只提示一次：`skip`，`why = immune`。
   - 收尾写 `immune`。
   - 免疫解除后，下一笔够两层的照常转一半。
   - 普通失血引起的既有结算不动。
3. **演练窗**：免疫样本的时间线与结论句改写，新句子是草稿，见下表。
4. **演练窗的签**：沿用 QA-Faithless-Scout 的局部做法，只动这一窗。
   - 选中浅字（`set_state_ink("on", INK)`）。
   - 能拿键盘焦点，拿着画金框；`StoneChip.focus_ring` 与 #1558 同一段。
   - 左栏重建后焦点留在同一个签上。
   - 新增 `chips()` 列出当前的签。
5. **重放工具**：免疫一步改期望；点签前先给焦点，截图里看得到金框。

## 测试

**新测 `tests/run/test_qa_nature_graft.gd`（23 条）**

1. 判定：
   - 免疫名单里有【枯萎】算免疫，撤掉就不算。
   - 没有对手不算免疫，另按「不在场」处理。
   - 普通对手不算。
2. 完全免疫：
   - 10 层不转，新生与不接枝一样；没有转出、发现或「没落下」；收尾 `immune`。
   - 整场签名与不接枝逐行一样。
   - 带凋零与收割：签名（含凋零扣的生命上限、收割）与收割层数都与不接枝一样。
   - 两笔都够两层、对手一直免疫：只提示一次，两笔新生都留下。
3. 免疫解除：对手 2 秒撤掉免疫，1 秒那笔提示一次不转，3 秒那笔 10 层留 5、转 5、落 5，收尾满足。对手身上的枯萎比不接枝多 5 层。对照组一直不撤，收尾仍是 `immune`。

**新测 `tests/ui/test_qa_nature_graft_chip_ui.gd`（25 条）**：中英 × 小大号，检查以下几点：

- 选中浅字，未选、悬停、不可用照旧。
- 组、样本、治疗、局面、做法的签都能拿焦点。
- 换样本、治疗、局面后，焦点还在同一个签上。
- 每个签按当前字体整句画得下（含「只缺 1」）。
- 别处的石片签不变。

**改原测**：`test_p07_nature_graft` 的免疫样本改为不转、新生原样、收尾 `immune`，签名一样；界面测改用新句子。

| 情况 | 结果 |
|---|---|
| 含 nature 的 5 个套件 | 861 项全过 |
| 用到石签的套件 | `test_stone_chips` 197、`test_bag_window_232` 71、`test_encyclopedia` 1019、`test_altar` 88、`test_theme` 182 全过；`check_scripts` EXIT 0（[suites.txt](evidence/2026-12-16-qa-nature-graft/suites.txt)） |
| 告警 | 只剩 `tools/field_kit/bake.gd` 3 条基线（#1364）（[warnings.txt](evidence/2026-12-16-qa-nature-graft/warnings.txt)） |
| 重放 | 中英大号、中文小号：18 步 0 不符，EXIT 0（[replay-zh.txt](evidence/2026-12-16-qa-nature-graft/replay-zh.txt)、[replay-en.txt](evidence/2026-12-16-qa-nature-graft/replay-en.txt)、[replay-zh-small.txt](evidence/2026-12-16-qa-nature-graft/replay-zh-small.txt)）；对照表 [table.md](evidence/2026-12-16-qa-nature-graft/table.md) |
| 截图（960 宽） | 中文大号 02 / 08 / 16、英文大号 07 / 16、中文小号 02 / 03：选中签浅字、焦点金框、「只缺 1」完整、免疫样本新句 |

变异（每个只改一处，跑完还原）：

| 变异 | 改了什么 | 失败 |
|---|---|---|
| no_immune_check | 去掉免疫判断（回到修复前） | 20 / 839，含凋零与收割那两条 |
| chance_used | 免疫那笔也算用掉机会 | 3 / 839 |
| no_ink | 选中签不换浅字 | 4 / 840 |
| no_focus_keep | 重建后不还焦点 | 12 / 840 |
| old_trim | 石签按修复前画法限宽 | 2 / 840（中文小、大号「只缺 1」） |

## 待 Codex 定（措辞，均为草稿）

| 键 | 中文 | 英文 |
|---|---|---|
| l_immune | %s 秒 · 实回 %s，对手不吃%s：%s 层%s照常留下 | %s s · %s restored, the foe is immune to %s: the %s %s all stay |
| v_immune | 对手不吃%s，没人接：%s照常留下，不满足发现条件 | The foe is immune to %s, no one to take it: the %s stayed, the discovery condition is not met |

照「对手已不在场」那两句的格式写。

## 未做（留检验线）

- 实战里先免疫再解除的真实来源：现有内容的免疫是开战就定的名单；测试用一条只给测试的规则在 2 秒撤掉。
- 轮回、重放与两侧隔离只跑了原有用例；免疫样本的轮回组合没另加。
- 退出日志（ObjectDB / 资源）：按记录由检验线用清场方法核。
- 没跑快速档全量；没加变更记录行。
