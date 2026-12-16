# QA-Faithless-Choice · L1-04 实局接入增量（修复线）

- 来源：[QA-Faithless-Choice](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Choice.md)「2026-12-16 · L1-04 实局接入增量」，设计决定 [acceptance#sun-and-faithless](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#sun-and-faithless) 第 3～5 条（main `1433329a9`）。
- 分支：`fix/QA-Faithless-Run`，从一线 `collab/p07-l1-04-faithless-run-r1` 当前头 `9c90c0fe8`（可测 `d4cfdcd8c`）切出，PR 回该分支。不改一线开发分支。
- 代码 + 测试：`2befeea21`（默认关闭）、`817d79a7c`（牌面与左栏）、`d32e64b84`（第二轮：sun-preview 定稿，见第 4 节）。
- 证据：[evidence/2026-12-16-qa-faithless-run/](evidence/2026-12-16-qa-faithless-run/)。

## 1 默认关闭

**原因**：`GameFlow.choose_god` 直接调用 `P07FaithlessRun.note_choice` 记旗标，出发时直接调用 `P07FaithlessRun.start` 写本趟记录，都没看试验开关。正式档里点「无信者」也会记旗标、6 级出专属牌。

**改动**：两处都挂到 `settings.earth_trial` 后面（和狩猎 L1-03 同一个开关，默认关）。关着时照原路：不记旗标、不写本趟记录、6 级位只有通用牌、求饶照旧。开前留下的旗标在关着时不生效。场景测试、工具的两种出发都显式开试验。

## 2 牌面（第 3、4 条）

- 圆章里放图：谈判 = 天平（用求饶天平的梁、盘、座勾成白线稿），讨个价 = 偷袭标记（`skills/ambush` 的兜帽与匕首）配金币（`tip/coin`）。`assets/ui/level/faithless_01P2.png`、`faithless_01S2.png` 各 56 px + `@2x` 112 px，和通用牌一样按墨色染色。
- 牌名下一行写「常驻 / 主动」，英文 Passive / Active。
- 首行照裁定原文（中英）。第二行详情第一轮是草稿，第二轮已按 sun-preview 定稿替换（见第 4 节）。

## 3 天平左栏（第 5 条）

- 上方：原总报价、托盘估值、谈判（物名与多抵；托盘空时就地说明）。
- 中段一行：「讨个价 / 取消讨价」键在左，右边两行写实际省多少金、偷袭余次变化（开关只预览，成交才扣）。省不了钱时就地写原因（已抵足、省不了钱、次数用完、这一回已用）。
- 底部：「还需补 N 金」用最大号字单列；多出时下面再写「多出 N，不找零」。第二轮改为按已放金币算，补足后写成交扣多少（见第 4 节）。
- 左栏放进竖向滚动框，最高 520 px，长了可滚。天平、成交、拒绝不动，仍在首屏。

## 4 第二轮：sun-preview 定稿（main `5aa5d7128`）

**补金步进（原因）**：加减键每次 10 枚，夹的只有钱包。讨个价后应付 14 时只能放 10 或 20，放 20 成交，实付 20、不讨价要 30，实际只省 10，却按名义省 12 扣了 1 次偷袭。

**改动**：

- 两牌天平（持谈判或讨个价、在无信这趟）：加键每步 10，最后一步只补到应付为止（0 → 10 → 14，再按不动）；减键退回下一格（14 → 10 → 0）。钱包不够就放到钱包为止。
- 托盘或讨价改变后，应付变少，已放的金币降到应付；应付变多不自动加，仍由玩家按。
- 左栏底部按已放金币写「还需补 N 金」；补足后改写「成交扣 N 金」/ "The deal takes N coins"（成交前的最终扣款；措辞为草稿），偷袭余次照旧在中段。
- 普通天平（没有两牌）一律照旧：每次 10，不夹。
- 核心在 `P07FaithlessRun.step_up / step_down / fit_coins / coin_cap`，天平屏只调用；`RansomScreen.coin_stepper()` 给测试点真键。

**文案定稿**：两牌第二行详情照表；牌标「专属 / Exclusive」；过期提示「天平有变，请重新确认。」/ "Offer changed. Confirm again."。

**旧档轻提示**（第 1 条，Codex 指给修复线；先核过 L1-04 分支 `9c90c0fe8` 之后没有新提交，没人在做）：

- 条件：试验开关开、信仰已开、现在无信（没奉神）也没拜访、没有明确选择记录（旗标为 0）。
- 出发页信仰横条里无信者那一格、键下面一行小字「再选一次无信者即可启用专属牌」/ "Choose Faithless again to enable exclusive cards."（英文为草稿）。
- 这时无信者的键写「选择」并能点（原先已选时键是灰的，点不了，「再选一次」无从做起）；点了记下旗标，提示消失，键回到「已选」。不弹窗、不自动立旗、不改旧档。

## 请 Codex 定（草稿）

- 「成交扣 %d 金」/ "The deal takes %d coins"。
- 旧档提示英文；提示出现时无信者键写「选择」能点（中文用原键名）。

## 测试

| 情况 | 结果 |
|---|---|
| 新测 `tests/run/test_qa_faithless_run.gd`：同槽同种子开关两路；开前留下的旗标关着时不生效；关着选神不动旗标 | 去掉开关：3 / 9 失败（[mutation_gate_removed.txt](evidence/2026-12-16-qa-faithless-run/mutation_gate_removed.txt)） |
| 新测 `tests/ui/test_qa_faithless_run.gd`：首行原文、详情、常驻 / 主动、圆章有图；正式场景 6 级位两张牌的图与标签；左栏上中下顺序、键与省金同一行、键名切换、还需补单列大字 | 不放图：2 / 35 失败（[mutation_no_icon.txt](evidence/2026-12-16-qa-faithless-run/mutation_no_icon.txt)） |
| 第二轮新测：补金步进（0 / 1 / 9 / 10 / 11 / 26、钱包不足、应付升降、普通天平）、底部两种写法、旧档提示五种条件；界面上真加减键、讨价开关后金币升降、成交实付与扣次、出发页提示与点后消失 | 去掉夹（等于修复前步进）：11 / 67 失败，其中「只付 14（比不讨价少 12）」复现了实付 20 的偏差（[mutation_no_coin_cap.txt](evidence/2026-12-16-qa-faithless-run/mutation_no_coin_cap.txt)） |
| 第二轮修复后 `faithless`（一线两份 + 新测两份） | 185 条通过 |
| `256`（求饶 8 套件）、`departure_383`、`earth_trial_ui`、`pantheon_377`、`level_372`、`card_wrap_437` | 886、111、128、226、292、25 条通过（[suites_after.txt](evidence/2026-12-16-qa-faithless-run/suites_after.txt)） |

一线截图工具补了两帧（0 旧档提示、6b 真加键补足），中英大号重出：出发页提示、6 级位两张牌、天平左栏关 / 开讨个价、补足（各 5 张，960 宽）。`tools/check_scripts.gd` 无解析错误，`tools/warnings.sh` 除基线 field_kit 外 0 条，字表无缺字。

## 未做

- 「旧确认待核」：原文是待核，留给检验线。
- 退出时的资源未释放日志：原文要求同基线对照，留给检验线。本次截图工具退出时仍有同类纹理日志。
- 「相同托盘两路比较最终钱包差」只在界面测试里比了实付与不讨价应付之差，没另开一局走不讨价那一路，留给检验线。
- 没跑全量；中号、小号截图没重出。

## 第三轮 · 英文定稿（acceptance#sun-live「答 #1545」，main `7918ce0ce`）

- 代码 `cdd313175`：
  - 补足后的英文由草稿改为 "You will pay %d gold"，中文「成交扣 %d 金」不变；仍只在补足后、成交前显示。
  - 出发页无信者键英文改为 "Select / Selected"（`pantheon.choose_none` / `pantheon.chosen_none`），中文「选择 / 已选」不变。旧档提示中英文均为定稿原文，未改。
- `tests/ui/test_qa_faithless_run.gd` 新增断言：提示期间键写「选择」，点后键写「已选」；中英两种语言下扣款、提示、选择、已选四处都与定稿原文一致。
- `qa_faithless_run` 71、`faithless_run` 189、`pantheon` 226 条通过；warnings 除基线 field_kit 外 0 条，字表无缺字。实际扣款、旧确认和退出诊断仍归排查线核实。

