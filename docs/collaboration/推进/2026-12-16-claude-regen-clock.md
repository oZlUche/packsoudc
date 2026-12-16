# 中途开始回复时从开战补算（修复线）

- 来源：二线（claude-2）做 L2-04/L2-05 时在 1J `9c4e7170c` 上发现，交修复线。未在检验未解决区建档；排查 Codex 如需编号可另建记录，本修复照填。
- 分支：`fix/regen-clock`，从 main `6fdc22b27` 切出，PR 回 main（不合并）。缺陷在 main 与所有 P07 开发分支上都在。
- 证据：[evidence/2026-12-16-regen-clock/](evidence/2026-12-16-regen-clock/)。

## 原因

战斗里的回复是懒结算：推进器每到一个时刻，按「距上次结算多久 × 当刻速率」补一次（`CombatantRuntime.settle_regen` → `ResourcePool.settle_regen`）。

旧代码在速率为 0 时整段跳过，不调用 `ResourcePool.settle_regen`，结算起点 `_regen_at` 就停在开战那一刻（或上一次有速率的时刻）。之后中途才开始回复，下一次结算从那个旧起点算起，把没有回复的那段也补上了。

二线的例子：1 秒起【回春】+5，3 秒撤掉。应回 10，实际回 15（1.5 秒时已经回了 7.5）。

现有内容里会碰到的（只读代码判断，未逐个实战复现）：

- 自然 5 级加时回血 `OvertimeRegenPerk`：第 30 秒起【回春】+8。开场没有回血的话，第一次结算会把前 30 秒也补上，最多 240 点（受生命上限截）。
- 自然轮转 `core/battle/faith/nature_cycle.gd` 按秒加【回春】层数。
- 蛮神怒气【不灭】`core/battle/faith/brute_rage.gd`：怒气层带生命回复。
- 【再生】（按生命上限百分比）折进生命回复速率，同一条路径。
- 耐力回复轴（【耐力回复】/【疲乏】）把速率从 0 拉起来或压到 0 再拉起来，同样补算。

## 改动

`core/battle/combatant_runtime.gd` 的 `settle_regen`：速率为 0 也调用 `ResourcePool.settle_regen(key, 0, now)`，回 0，但把起点推到当刻。生命那一支原本就对「燃血 / 菌血打到 0」这样做了（注释 175），现在速率和水果回血都为 0 时也一样；其他资源同理。公式、加成、截断都不变。

## 测试

新测 `tests/battle/test_qa_regen_clock.gd`（15 条）：

1. 生命：开场无回血，1 秒起 +5、3 秒撤、5 秒再开；逐段核当前生命。
2. 【再生】：2 秒起每秒 1%，到 4 秒只回 2。
3. 耐力：2 秒起 +4、3 秒撤、6 秒再开。
4. 对照：开场就有的回复照旧整段算。
5. 真实战斗推进：`BattleSim.run_context` 里 1 秒的规则加 5 层【回春】、3 秒的规则撤 5 层（布置本身先断言），日志里回血合计 10，收尾生命 50。

| 情况 | 结果 |
|---|---|
| 修复前（main `6fdc22b27` 原文件） | 9 / 15 失败，只剩布置与开场就有的回复通过（[before_fix.txt](evidence/2026-12-16-regen-clock/before_fix.txt)） |
| 修复后 | 新测 15 全过（[after_fix.txt](evidence/2026-12-16-regen-clock/after_fix.txt)）；快速档全量 59861 项只有 4 项失败，全是 main 上已有的 168 字体（`tools/field_kit/alchemy.gd` 的 奶/酪/俯），告警 11 条也是已有的 `tools/field_kit` 整数除法（#1364），没有脚本错误（[fast.txt](evidence/2026-12-16-regen-clock/fast.txt)） |

## 未做（待统一验证）

- 没造实战存档逐个复现上面列的内容；数值变化只会让这几类效果少回（去掉多补的那段）。
- 没加变更记录行（合并时按当时第一行 +0.01 补）。
