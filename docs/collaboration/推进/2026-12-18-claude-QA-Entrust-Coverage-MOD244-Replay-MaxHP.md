# QA-Entrust-Coverage · MOD-244 回放生命上限单降滞后 · r1（fix-06）

- 来源：[QA-Entrust-Coverage](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md) P2 MOD-244（线索 [#2156](https://github.com/oZlUche/packsoudc/pull/2156)），[检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-18-qa-replay-244-armor-240.md)。
- 分支：`c986f411a`（#1838 `collab/mod-10-settle-r1`）→ `fix/QA-Entrust-Coverage-MOD244-Replay-MaxHP-r1`，认领 `6a994b0b3`，代码 `efd9fbf3c`。

## 原因

`ResourcePool.set_max` 只在当前值跟着变时发 `changed`（上限加时同量加、上限降到当前值以下被截断）。上限降而当前值仍在新上限以内（80/120 → 80/105，衰竭每秒降上限时最常见）什么都不发，回放日志没有这一刻，`BattleView` 面板的分母要等下一条带 `max` 的 `resource_changed`（通常是下次掉血）才更新；暂停、跳转、BattleResult 存读都按日志重放，同样是旧值。

## 改动

- `core/battle/resource_pool.gd`：新信号 `max_changed(key)`，只在上限变了、当前值没变时发。`changed` 的发法不变。
- `core/battle/combatant_runtime.gd`：`bind_context` 接上它，记一条 `BattleEvent.RESOURCE_MAX`（{key, current, max}）。
- `core/battle/battle_event.gd`：新事件 `resource_max`，只进 `VIEW_EVENTS`（回放日志），没有规则监听，不入派发队列；不多发 `resource_changed`，OnResourceBelow、伤害统计、计量条都不受影响。
- `ui/battle/battle_view.gd`：`resource_max` 与 `resource_changed` 一样刷新面板（护甲打穿音效只看后者）。

耐力、护甲上限单降走同一条路。旧存档的回放日志没有这条事件，表现同修前。

## 测试

新套件 `tests/ui/test_qa_mod244_replay_max.gd` 41 项：资源池四种情形的信号；检验线构造 80/120 → 80/105 → 75/75 → 90/90 的播放、暂停、跳转、回跳、两轮存读；阈值反击场景（开关追踪）受击 [7, 6]、实伤 [676000, 116000]、77 秒 1 方胜、反击 6 次与修前一致，衰竭段面板 58/75、58/70、58/85、42/65 同刻更新。变异：不发 `max_changed` 14/41 失败，界面不处理 9/41 失败。检验线原探针 long244 61 秒 617/1190（修前 1195）、replay244 结果数值不变。快速档 459 套件 62518 项通过，警告 0（改名后）。日志见 [evidence](../../reports/testing/evidence/2026-12-18-qa-mod244-replay-max/tests.txt)。

## 未测与交接

- 仅无头；未做图形像素、中英文多字号与实机。
- 旧战斗记录里没有 `resource_max`，回看旧记录仍是旧表现。
- MOD-244 候选 #2156 不改 `resource_pool.gd` 与回放层，合流时无文件冲突；其分段回复账若统计 `VIEW_EVENTS` 全集，需要知道多了这一类。
