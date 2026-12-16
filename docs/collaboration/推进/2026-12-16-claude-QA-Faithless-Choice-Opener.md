# QA-Faithless-Choice · L2-03 伤害覆盖补充（修复线）

- 来源：[QA-Faithless-Choice](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Faithless-Choice.md)「2026-12-16 · P07-L2-03 伤害覆盖补充」：「检验线查现有样本，缺项由修复线补」。裁定 [acceptance#opener-rules](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#opener-rules) 第 3～6 条（main `d9a7c0ab2`）。
- 分支：`fix/QA-Faithless-Choice-Opener`，从二线 `collab/p07-l2-03-andreus-opener-r1` 当前头 `8bdae2ce9` 切出，PR 回该分支。不改二线开发分支。
- 代码 + 测试：`9e3f33038`。
- 证据：[evidence/2026-12-16-qa-faithless-choice-opener/](evidence/2026-12-16-qa-faithless-choice-opener/)。

## 缺项

二线交件写明演练只有物理武器，没有单列敌方反击与反伤。按记录补了这几项：非物理且带倍率与防御的首击、攻击途径的反击、反伤、付生命、全挡、护甲吸尽，以及假退与先手是否各判各的。3 秒同刻超时的负例也保留。

## 查出的问题（已改）

**假退恰好 3 秒时被反击放手。** 裁定第 5 条与 andreus-opener 条都写了：等待区间不含 3.0 秒，到点先按超时发动，+12，不二次触发。

- 复现：假退那件 a，另一件 b 也在 3.0 秒出手，且同刻排在 a 之前（棋盘上先放 b）。b 打中后，对方反击。
- 反击被护甲吸尽时，假退按「等到了、没掉血」放手，加了 20。反击见血时加的是 12，但记成「等到了」，不是超时。见 [before_fix_3s.txt](evidence/2026-12-16-qa-faithless-choice-opener/before_fix_3s.txt)。
- 二线原样例 `a2_edge_30` 是对方自己的武器在 3 秒出手。那时 a 先到点，所以没暴露。
- 原因：`P07AndreusOpenerEffect._damage` 只看对方攻击途径，没看时间是否已到 `until`（开战 + 3 秒）。
- 改动（`core/run/faith/p07_andreus_opener_effect.gd`）：`now >= until` 时不再由挨打放手，交给 a 在 3 秒的那次超时出手。其余不动。

## 新测试 `tests/run/test_qa_opener_damage.gd`（43 项）

全部用真实 `BattleSim`。我方是安德烈乌斯本人的数，武器、对方反击件和反伤件都是短剑的借数副本，改了类型、代价或扳机。

- `run_bonus_raw`（第 3 条）：
  - 火焰短剑原伤 10，对方易伤 +10%、护甲 4。先手 +3 那一下和原伤 13 的那一下逐项相同：类型火焰，原始 13，护甲吃 4，掉 10.3。同一刻只有一包伤害。
  - 火焰假退 3 秒超时：10 + 12 + 3 = 25，和原伤 25 的那一下一样。
  - 物理先手对格挡 5：和原伤 13 一样挡 5、掉 8，没有绕过格挡。
  - 现状一项（待 Codex 定，见下）：有【炽烈】时加值不放大。
- `run_counter`（第 4、6 条）：b 0.5 秒打中招来反击 6。
  - 反击见血：放手 +12，先手同刻中断（b 那一下用了 +3）。
  - 护甲吸尽：放手 +20，先手不断（a 拿第二下 +6，共 36）。
  - 格挡 8 全挡：+20，先手三次都用上。
- `run_reflect_and_cost`（第 4、6 条）：
  - 反伤 5：先手中断（原因「别的伤害」，途径不是攻击），假退不放，等到 3 秒超时 +12。
  - b 用 3 点生命付代价：先手 0.5 秒中断，付完之后那一下不加。假退不放，等到 1.2 秒敌方首击 +12。
  - 只付耐力：先手照常 +3、+6，1.2 秒挨打才断。
- `run_edge_3s`（第 5 条）：b 也在 3 秒出手并招来反击。b 排前排后、反击见血或被吸尽，四种都按超时 +12，没有放手，假退只加一次。

变异：去掉这次加的 3 秒判断，43 项里 4 项失败，都是 b 排在前面的两种。见 [mutation_no_3s_guard.txt](evidence/2026-12-16-qa-faithless-choice-opener/mutation_no_3s_guard.txt)。

相关套件见 [suites.txt](evidence/2026-12-16-qa-faithless-choice-opener/suites.txt)：

- `andreus` 3 套 839 项、`faithless` 5 套 1028 项通过，二线原有的 `a2_edge_30`、取消退回、两段只加一次都在内。
- `check_scripts` EXIT 0。
- warnings 本次 0 条，另有 3 条是 bake.gd 旧有的（#1364）。

没有界面改动，没有截图。

## 请 Codex 定

1. **攻方增伤要不要放大加值。** 裁定写「沿用原类型、倍率与防御」。现在加值在受伤前才加进原始伤害，已经错过攻方的类型增伤（【炽烈】【锋锐】等，伤害管线第 1b 步）。【强攻】在武器属性上，同样不放大加值。守方的易伤、格挡 / 庇护、护甲都照常作用在加值上。
   - 例：火焰 10 + 先手 3，有【炽烈】×5（+15%）时原始 14.5；直接打 13 是 14.95。数值见 [attacker_multiplier.txt](evidence/2026-12-16-qa-faithless-choice-opener/attacker_multiplier.txt)。
   - A：维持现状，加值只吃守方倍率和防御。和日神借明在受伤前改原始伤害的做法一致。
   - B：加值也吃攻方类型增伤。可以在受伤前按攻方类型轴折算加值，或改在出手时并进原伤，后者和「下一下 +N」（PrimeNextHit）的位置相同。
   - 测试里这一项按现状写，标了「待 Codex 定」。
2. **武器本身付生命时的中断原因。** 结果正确：先手中断，付完之后那一下不加。但记录写的是「生命比先前少了」（`hp_lower`），不是「付了生命代价」（`cost`）。付生命的资源事件要等到这一下受伤前之后才到，先手在受伤前就按「比先前少」断了。是否要区分、演练里怎么写，请定。

## 留给检验线

非物理带倍率与防御、反击、反伤、付生命、全挡、护甲吸尽，都只在这份借数小样本里实测过。二线正式演练场景、同趟路线和真实敌人没有复测。

## 补：Codex 裁定（acceptance#damage-labels，main `d33eeed9a`）

裁定见 [acceptance#damage-labels](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#damage-labels)「#1562 选 A」与「付生命」两条。代码 `9ab035fd6`：

- **加值口径选 A**：牌面固定点数在武器与攻方增伤之后加入，再一起过守方倍率与防御。现有做法就是这样，代码不改。测试里那一项改为按裁定断言：火焰 10、【炽烈】15%、先手 3，守方前 14.5；之后过易伤 +10% 与护甲 4，掉 11.95。
- **付生命扣血当刻中断**（`core/run/faith/p07_andreus_opener_effect.gd`）：
  - 原来武器自己付生命时，付款事件要等这一下打完才轮到规则听到。先手在受伤前看到生命变少，就按 `hp_lower` 断了。
  - 现在受伤前看到生命变少时，先查日志里规则还没听到的那几条：若这段生命差全由付生命（资源事件 `reason = cost`）造成，记 `cost`，否则记 `hp_lower`。查找范围从规则最后一次听到生命变化的那条事件之后算起（新字段 `hp_seq`），不往前猜。
  - 付款事件晚到时，先手已经断了，不再提示第二次。
- **演练写法**（`ui/game/p07_andreus_opener_window.gd`）：
  - 能确定是支付：「X 秒 · 支付生命，先手中断，余下 N 次作废 / X s · Health spent. First Strike interrupted. Unused: N」。
  - 只有生命差：「X 秒 · 生命减少，先手中断，余下 N 次作废 / X s · Health lost. First Strike interrupted. Unused: N」。
  - 前半句用裁定原句，后半句沿用原来那一行的「余下 N 次作废」。原 `y_cost`、`y_hp_lower` 两条不再使用，已删。
- 3 秒同刻按超时 +12 只一次，见上文，不变。

测试 `tests/run/test_qa_opener_damage.gd` 现为 52 项：

- 付生命那一场改为断言 `cost`，且只中断一次。
- 新 `run_paid_or_lost`：第二件出手时先以效果途径伤自己 2，再打对方。这时受伤前只看得出少了 2，记 `hp_lower`，那一下不加，后到的伤害事件不再提示。
- 中英两种写法各核一遍，都含裁定原句。

变异：付款检查永远返回 0（等于改前），52 项里 5 项失败，见 [mutation_no_paid_check.txt](evidence/2026-12-16-qa-faithless-choice-opener/mutation_no_paid_check.txt)。

相关套件见 [suites_ruling.txt](evidence/2026-12-16-qa-faithless-choice-opener/suites_ruling.txt)：

- `andreus` 839、`faithless` 1037 通过。
- `check_scripts` EXIT 0。
- warnings 本次 0 条，另有 3 条是 bake.gd 旧有的。

顺带看到一点，没有改：武器自己打自己的一下若走攻击途径，会被当作这件武器这次出手的「首次自主命中」，先手加值加在打自己的那一下上。测试改用效果途径伤自己，避开了这种情况。是否要限定「命中对方」，请 Codex 看。

## 补：只加给对手（Codex 裁定 hunt-route-target）

裁定见 [acceptance#hunt-route-target](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#hunt-route-target)「答 #1562」（main `6fdc22b27`），答上一段末尾那一点：先手与佯退的加值只给该次自主出手的对敌有效命中；自伤不加伤、不占对敌首段；自伤实扣仍立即断先手，全挡则保留；自伤不能放出佯退；放手后没有对敌命中，本次加值作废。

代码 `ecfee3faa`：

- `P07AndreusOpenerEffect.hit_why` 在查这次出手、记「已用过的出手」之前，先看受击者。受击者不是对手（自己或同侧），就返回 `not_foe`，不加伤，也不记这次出手已用。之后同一次出手打到对手的那一段仍算首段。
- 其余不动：
  - 自伤实扣：对敌那一段受伤前看到生命变少，按「生命减少」断先手；自伤被全挡则不断。
  - 自伤不是对手攻击，`_damage` 原本就不放佯退。
  - 佯退那次出手如果只打到自己，没有合格命中。这次出手听到后按原来的「那一下没有命中」作废，下一次出手不加。

测试 `tests/run/test_qa_opener_damage.gd` 新 `run_self_hit`，同一件同次出手「先用攻击途径打自己 2，再打对手」：

- 自伤被格挡 8 全挡：自伤原始仍是 2；对敌那一段拿先手 +3（4 + 3）；先手不断；佯退仍等到 1.2 秒敌方首击。
- 自伤实扣 2：对敌那一段之前就按「生命减少」断，一次没用；对敌段无先手，自伤也没加；只提示一次；佯退等到 1.2 秒。
- 佯退那件也先伤自己：3 秒超时出手只加一次 +12，落在对敌那一段（10 + 12 = 22），自伤仍是 2，不放手。
- 佯退那件只打自己：3 秒那次记「没有命中」，加值作废；没有被自己放手；下一次出手原样 10。

改前与改后对照：改前（去掉受击者检查，等于 `9ab035fd6`）66 项里 7 项失败。见 [self_hit_before_after.txt](evidence/2026-12-16-qa-faithless-choice-opener/self_hit_before_after.txt)。

- 自伤拿走了 +3，原始变 5。
- 对敌段只剩 4。
- 佯退 +12 落在自伤上，自伤 17、对敌 10。
- 只打自己时，+12 也加在自伤上。

改后 66 项全过。

相关套件见 [suites_self_hit.txt](evidence/2026-12-16-qa-faithless-choice-opener/suites_self_hit.txt)：`andreus` 839、`faithless` 1051 通过；`check_scripts` EXIT 0；warnings 只有 bake.gd 旧有 3 条。

正式物品可达性：扫了 `data/authoring` 全部 JSON，找「对自己造成伤害」的效果。只有流血、中毒、灼血、灼烧四个状态的每跳伤害，属于持续伤害、没有来源物品，本来就不算命中。没有一件物品在自主出手里用攻击打自己。所以现在只有测试里的借数武器能触发这个组合。

