# QA-Faithless-Choice · L1-04 实局接入增量（修复线）

- 来源：[QA-Faithless-Choice](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Choice.md)「2026-12-16 · L1-04 实局接入增量」，设计决定 [acceptance#sun-and-faithless](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#sun-and-faithless) 第 3～5 条（main `1433329a9`）。
- 分支：`fix/QA-Faithless-Run`，从一线 `collab/p07-l1-04-faithless-run-r1` 当前头 `9c90c0fe8`（可测 `d4cfdcd8c`）切出，PR 回该分支。不改一线开发分支。
- 代码 + 测试：`2befeea21`（默认关闭）、`817d79a7c`（牌面与左栏）。
- 证据：[evidence/2026-12-16-qa-faithless-run/](evidence/2026-12-16-qa-faithless-run/)。

## 1 默认关闭

**原因**：`GameFlow.choose_god` 直接调用 `P07FaithlessRun.note_choice` 记旗标，出发时直接调用 `P07FaithlessRun.start` 写本趟记录，都没看试验开关。正式档里点「无信者」也会记旗标、6 级出专属牌。

**改动**：两处都挂到 `settings.earth_trial` 后面（和狩猎 L1-03 同一个开关，默认关）。关着时照原路：不记旗标、不写本趟记录、6 级位只有通用牌、求饶照旧。开前留下的旗标在关着时不生效。场景测试、工具的两种出发都显式开试验。

## 2 牌面（第 3、4 条）

- 圆章里放图：谈判 = 天平（用求饶天平的梁、盘、座勾成白线稿），讨个价 = 偷袭标记（`skills/ambush` 的兜帽与匕首）配金币（`tip/coin`）。`assets/ui/level/faithless_01P2.png`、`faithless_01S2.png` 各 56 px + `@2x` 112 px，和通用牌一样按墨色染色。
- 牌名下一行写「常驻 / 主动」，英文 Passive / Active。
- 首行照裁定原文（中英）。第二行详情：
  - 谈判「向下取整；同价时算先放上托盘的那件；不找零」/ "Rounded down; among equal values, the one put on first counts; no change."
  - 讨个价「向下取整；成交才扣，不足、撤回或拒绝不扣；不找零」/ "Rounded down; spent only on a deal, not when short, withdrawn or refused; no change."

## 3 天平左栏（第 5 条）

- 上方：原总报价、托盘估值、谈判（物名与多抵；托盘空时就地说明）。
- 中段一行：「讨个价 / 取消讨价」键在左，右边两行写实际省多少金、偷袭余次变化（开关只预览，成交才扣）。省不了钱时就地写原因（已抵足、省不了钱、次数用完、这一回已用）。
- 底部：「还需补 N 金」用最大号字单列；多出时下面再写「多出 N，不找零」。
- 左栏放进竖向滚动框，最高 520 px，长了可滚。天平、成交、拒绝不动，仍在首屏。

## 请 Codex 定（草稿）

- 两张牌第二行详情的中英措辞。
- 牌面标签英文 Passive / Active。
- 键名英文「Cancel haggle」。
- 中段两行「用 1 次偷袭，少付 %d 金」「偷袭 %d 次 → 成交后 %d 次」沿用一线原句，没改。

## 测试

| 情况 | 结果 |
|---|---|
| 新测 `tests/run/test_qa_faithless_run.gd`：同槽同种子开关两路；开前留下的旗标关着时不生效；关着选神不动旗标 | 去掉开关：3 / 9 失败（[mutation_gate_removed.txt](evidence/2026-12-16-qa-faithless-run/mutation_gate_removed.txt)） |
| 新测 `tests/ui/test_qa_faithless_run.gd`：首行原文、详情、常驻 / 主动、圆章有图；正式场景 6 级位两张牌的图与标签；左栏上中下顺序、键与省金同一行、键名切换、还需补单列大字 | 不放图：2 / 35 失败（[mutation_no_icon.txt](evidence/2026-12-16-qa-faithless-run/mutation_no_icon.txt)） |
| 修复后 `faithless`（一线两份 + 新测两份） | 153 条通过 |
| `256`（求饶相关 8 套件）、`level_372`、`card_wrap_437` | 886、292、25 条通过（[suites_after.txt](evidence/2026-12-16-qa-faithless-run/suites_after.txt)） |

一线截图工具中英大号重出：6 级位两张牌、天平左栏关 / 开讨个价（各 3 张，960 宽）。`tools/check_scripts.gd` 无解析错误，`tools/warnings.sh` 除基线 field_kit 外 0 条，字表无缺字。

## 未做

- 「旧确认待核」：原文是待核，留给检验线。
- 退出时的资源未释放日志：原文要求同基线对照，留给检验线。本次截图工具退出时仍有同类纹理日志。
- 第 1 条「旧档无记录时在出发处轻提示『再选一次无信者即可启用专属牌』」：不在本记录范围，没做。请 Codex 定由谁做。
- 没跑全量；中号、小号截图没重出。
