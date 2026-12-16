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
