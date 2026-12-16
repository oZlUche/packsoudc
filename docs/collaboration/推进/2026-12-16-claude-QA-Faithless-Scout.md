# QA-Faithless-Scout · 探头没有计入藏身（修复线）

- 来源：[QA-Faithless-Scout](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Scout.md)，裁定 [acceptance#scout-block](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#scout-block) 1V 第 1～3 条（main `5aa5d7128`）。
- 分支：`fix/QA-Faithless-Scout`，从二线 `collab/p07-1v-faithless-scout-r1` 当前头 `8aa83e474`（代码 `2a4d9c97e`）切出，PR 回该分支。不改二线开发分支，不动公共战斗代码。
- 代码 + 测试：`81527ab1c`。
- 证据：[evidence/2026-12-16-qa-faithless-scout/](evidence/2026-12-16-qa-faithless-scout/)。

## 原因

探头（`P07FaithlessScout.scout`）用 `trial` 试演开场 4 秒，「首次掉血」取的是试演里第一次扣血，不经过藏身。开战演练（`fight_trial`）另用 `hide_ledger` 把藏身算进去。神射手样例：他 1.0 秒第一下扣 8，藏身全挡，2.0 秒才真掉血。探头报 1.0，开战报 2.0，界面测试和重放各自接受了一边。

## 改动

- `core/run/faith/p07_faithless_scout.gd`：
  - `trial` 多记 `other_loss`：既不是敌方直接命中、也不是持续伤害的掉血。藏身管不到它。
  - 新 `with_hide(try, on)`：`on` = 付款那一刻藏身在手、包里留着空位（`hide_why() == ""`）。按藏身账本找第一下真扣血的，和 `other_loss` 取早者，作为 `loss`。原值留在 `loss_base` 作对照。`hide` 记藏身挡在哪一下、挡了多少、是否全挡。
  - `scout` 付款后的那份估算改用 `with_hide`。再看、读档仍给当时那一份，摆法变了只提示，不刷新、不再收费（原逻辑）。
- `ui/game/p07_faithless_scout_window.gd`：
  - 标题照裁定「按当前摆法估算开场 4 秒（不计随机效果）」。
  - 行名「预计首次掉血」。英文 "no random effects" / "Expected first Health lost" 是草稿。
- 同步预期：
  - 界面测试神射手一步 1.0 → 2.0。
  - 工具重放「探头」一步核 2.0 与基础 1.0。
  - 表格多一行「藏身 + 探头」，原「探头神射手」注明只拿探头。

## 测试

新测 `tests/run/test_qa_faithless_scout.gd`，期望全是手写常数，不拿探头和开战演练互证：

- `run_ledger_cases` 手写命中序列：
  - 18 全挡看下一下；19 剩 1 当刻掉血。
  - 毒蛇同一刻两颗只挡第一颗，仍是 1.6 秒。
  - 持续伤害先到，报持续伤害那一刻。
  - 4 秒里只有一下且全挡：未见。对手有东西没摆上时：未知。
  - 护甲先吃成 0 的那下不算。
  - 别的掉血更早：报那一刻。
  - 早停前没掉血：未见。
  - 没拿藏身：等于基础值。
- `run_peek_sample` 神射手样例：
  - 藏身 + 探头报 2.0 秒，基础 1.0 秒，藏身挡在 1.0 秒那下。
  - 付款后填掉空位再看：仍是 2.0，说背包变了，不再花时间。
  - 毒蛇 1.6 秒。
  - 只拿探头：1.0 秒。
  - 新副本付款前填掉空位：1.0 秒。

| 情况 | 结果 |
|---|---|
| 变异：`scout` 不算藏身（等于修复前） | 4 / 504 失败：新测 2 条、界面测试中英 2 条（[mutation_no_hide.txt](evidence/2026-12-16-qa-faithless-scout/mutation_no_hide.txt)） |
| 修复后：新测；`faithless`（1T、1V 核心与界面、新测） | 18；1003 条通过（[suites_after.txt](evidence/2026-12-16-qa-faithless-scout/suites_after.txt)） |
| 工具重放中英 | 20 步 0 不符，样例、物品编号、全局随机流、user:// 不变（[replay_zh.txt](evidence/2026-12-16-qa-faithless-scout/replay_zh.txt)、[replay_en.txt](evidence/2026-12-16-qa-faithless-scout/replay_en.txt)） |
| 表格 | [table.md](evidence/2026-12-16-qa-faithless-scout/table.md) |

截图：中英大号「探头」一帧（960 宽）。`tools/check_scripts.gd` 无解析错误，`tools/warnings.sh` 除基线 field_kit 外 0 条，字表无缺字。

## 未做（留给检验线 / 请 Codex 看）

- 记录第 3 条：缺对手配置、随机目标选择、隐藏阶段对三行各自的影响，以及只看公开信息、同章同点只计一次、猎手移动与体力耗尽的结算优先级，是「补核」。只沿用原逻辑：对手有东西没摆上时，没见到的行写未知。
  - 没改的一点：试演里随机挑目标时取第一项，目前不把对应行标未知，因为分不出影响哪一行。是否要整行标未知，请 Codex 定。
- 「中英大号选中战点的深色文字」：截图里选中的战点键是公用石片键的按下样式，深底深字难认。这是公用控件的样式，本修复没改，请 Codex 定改法。
- 没跑全量；只重出了「探头」一帧截图。

## 第二轮 · 按 Codex 答复（main `b79222e96`，记录「#1552 补充证据与设计答复」）

代码 `8b56a96f0`（基线仍是 `8aa83e474`）。上面「未做」里请 Codex 定的两点，按答复改完。

### 随机挑选与缺配置

- 试演原来遇到「两个以上候选里随机挑一个」时取第一项（残心、气功、以血还血、地柱等）。现在 `Calm` 记下第一次这种挑选：当时的事件号和战斗时间。只有一个候选的不算；几率判定照旧按「不中」，即标题写的「不计随机效果」。
- 试演的每一行都带事件号。`scout_rows` 这样判：
  - 在挑选之前发生的行照写。例如挨打后随机还手，那一下掉血照写。
  - 挑选之后才发生的行写「未知」，窗口内没发生、但挑选过的行也写「未知」。
  - 只有窗口内没挑选、也没缺配置，且确实没发生，才写「前 4 秒内未见」。
- 先出手那行两边各写各的。你 0.9 秒先出手、1.2 秒才挑选时，照写「你先出手」，对手那边写「未知」。挑选和你出手在同一刻时，对手可能同一刻出手，整行写「未知」。
- 倒下那行只在确定时才写。
- 缺对手配置（有东西没摆上）：三行都写「未知」。原来自己缺耐那行仍写「未见」，但对手的东西可能减速你、耗你的耐力，分不出影响，按答复一并写未知。1V 的原测试期望同步改了。
- 藏身：藏身挡下第一下之后，下一下在挑选之后，就写「未知」。不算藏身的对照照旧。
- 已付费快照不重算。修复前付费、没记挑选的快照，掷过随机就按从头挑过看（全写未知）；一次没掷的照写。
- 隐藏阶段：现有敌人数据里没有隐藏阶段（战斗里的「阶段」只有日神昼夜，是公开的），这次没有对应的行要标。以后加隐藏阶段的敌人时，需要按同样办法把那一刻记成挑选。

### 文字

- 标题英文 "Opening %d seconds with this layout (random effects excluded)"。
- 行名英文 "Estimated time to first Health loss"。
- 「未知 / Unknown」不再带括号说明。

### 选中态与键盘焦点（只在这个演练窗）

- 演练窗里的签：战点、牌、通用牌、托盘。选中时用浅字（窗口的 INK）；未选、悬停、不可用的字色不动。
- 签能拿键盘焦点，拿着时沿边画金色框。点了之后两栏会重建，焦点留在同一个签上。
- `StoneChip.focus_ring(color)` 是新开关，只有这个窗口打开它。别处的石片签照旧不拿焦点、不画框，不改全局石片主题，界面的 `add_theme_*` 计数没增加。
- L2-03 安德烈乌斯演练窗走单独的修复分支，见那边的简报。

### 结果

| 情况 | 结果 |
|---|---|
| 变异：不看挑选 / 不换浅字 / 重建后不还焦点 | 11 / 2 / 2 条失败，共 57 条（[mutation_r2.txt](evidence/2026-12-16-qa-faithless-scout/mutation_r2.txt)） |
| `faithless` 6 个套件；`test_theme`；`test_stone_chips` | 1042、182、52 条通过（[suites_r2.txt](evidence/2026-12-16-qa-faithless-scout/suites_r2.txt)） |
| 工具重放中英（选战点、探头前先给键盘焦点） | 20 步 0 不符（[replay_r2_zh.txt](evidence/2026-12-16-qa-faithless-scout/replay_r2_zh.txt)、[replay_r2_en.txt](evidence/2026-12-16-qa-faithless-scout/replay_r2_en.txt)） |

截图（大号，960 宽）：
- 选中神射手、带焦点框：[中](evidence/2026-12-16-qa-faithless-scout/p07_1v_zh_large_07_target_r2.jpg)、[英](evidence/2026-12-16-qa-faithless-scout/p07_1v_en_large_07_target_r2.jpg)
- 探头：[中](evidence/2026-12-16-qa-faithless-scout/p07_1v_zh_large_09_peek_r2.jpg)、[英](evidence/2026-12-16-qa-faithless-scout/p07_1v_en_large_09_peek_r2.jpg)

`check_scripts` 无解析错误，`warnings.sh` 只有基线 3 条，字表无缺字。

没做：
- 小号截图、真实带随机挑选的整场试演。挑选用例是手写事件号的构造。
- 「开战（演练）」那几行是演练本身的结果，不是估算，没改。
- 没跑全量。
