# QA-Refresh-Pending / QA-Refresh-Quote / QA-Refresh-Warn：词条刷新三项返修

- 记录：main `docs/collaboration/qa/未解决区/QA-Refresh-Pending.md`、`QA-Refresh-Quote.md`、`QA-Refresh-Warn.md`（#1375 交接）。
- 分支：直接推 `collab/p05-4-refresh`（PR #1375 → collab/p05-3-gold），同时并入 `fix/QA-Craft-Order`（#1378）。
- 提交：Pending + Quote `afa2b5eb0`；Warn `00637939f`；并 Craft-Order `3b7d290cd`；补测 / 简报 `4e677a130（改名 + 已结清重放），简报随后一提交`。

## QA-Refresh-Pending（异常待选换新可覆盖非目标位）

原因：`pending_why` / `choose` 只拿 before 和实例比，没核验待选记录自身，改坏的 slot / op / new 照样能换新。

改法：`AffixRefresh.pending_consistent(meta, inst, db)`，读档恢复和提交换新都过一遍：
种类 = refresh；op 是整数且等于 `process_ops`；slot 是整数、在范围内且等于 before 的锁位；old 等于 before 那一位；
new.id 非空、不同于 old、来源 = process、在该位候选里；new.value 等于按规则算出的值。
任何一项对不上 → `refresh.pending_bad`（「这次刷新的记录对不上，只能保留原词条收尾」）：换新拒绝且零变化；留旧照常收尾（清待选、摘保护、不退不扣不重抽），词条停在提交前。界面 RefreshBox 传入物品库，换新键灰着、留旧键可点。

## QA-Refresh-Quote（待选重交只比对报价前缀）

原因：`GameFlow.refresh_affix` 用 `begins_with` 判同一请求。

改法：付费时把完整报价写进 `process_pending.key`；重交只在完整报价逐字相等时返回已存待选，其余一律 `refresh.pending` 拒绝，不扣不抽、待选原样。

## QA-Refresh-Warn（英文大字号下首次付费提示落在视口外）

原因：提示排在【付费刷新】键下面，纸高约 300 像素，大字号 / 英文时被挤出可视区。

改法：RefreshBox 确认区 = 费用、余额、（未锁位时）锁位 / 留旧也收费提示、原因、付款 / 取消键，提示在键之前；`rebuild` 后 `call_deferred(reveal)` → `ScrollContainer.ensure_control_visible(确认区)`；底边留 6 像素（滚动值取整会少滚 1 像素）。

## 测试

- `test_p05_refresh.run_b9`：用付费时的完整报价重交成功；同 op 同 uid 前缀、缺一字、多一字、同前缀异价（`|80|`→`|81|`）四种都拒绝，零变化；对照组换新结清后拿付费时那份报价重放：拒绝、零变化。
- `test_p05_refresh.run_pending_bad`：对照（没改坏照常换新）+ 7 种改坏（选位 0、操作号 8、新条 id flat、新条值 77、来源 loot、种类 reroll、旧条值 99）：读档说对不上、换新拒绝零变化、留旧收尾后 920 金 / 960 尘 / 操作号 1、待选清、保护摘、词条不变、磁盘一致。
- `tests/ui/test_p05_refresh_ui.frame_refresh_warn_visible`：中英 × 小中大六档，提示与付款键同在确认区、提示在前、全局矩形都在滚动视口内；反例撑高滚回顶判不可见，再 reveal 回到可视；取消零扣、切语言重画、同位再刷（已锁位不再提示）、待选重进、两次付费各扣一次。
- 对照旧代码：Quote 旧判定 4 项失败；Pending 旧校验 44 项失败；Warn 旧排法（提示在键后、不滚动）23 项失败，见 `docs/reports/testing/evidence/2026-12-15-qa-refresh/mutation_warn_after_key.txt`。

| 命令 | 结果 |
| --- | --- |
| `godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_refresh`（两套件） | 362 通过，EXIT 0（4e677a130） |
| `bash tools/test.sh --full`（`3b7d290cd`） | 63015 项 / 460 套件全过，SCRIPT ERROR 0；唯一失败是警告门 1 条 SHADOWED_VARIABLE（refresh_box.gd 局部变量 scroll 与新函数同名），4e677a130 已改名 |
| `bash tools/warnings.sh` | 4e677a130：共 0 条，EXIT 0 |

## 待统一验证

真机英文大字号下首次刷新时提示是否一眼可见、滚动是否顺：没上真机，待统一验证。
