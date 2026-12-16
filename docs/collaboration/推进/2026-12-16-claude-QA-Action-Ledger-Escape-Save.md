# QA-Action-Ledger#escape-13dd · L1-16 脱身保存与同号请求（fix-03 r1）

- 来源：[QA-Action-Ledger#escape-13dd](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Action-Ledger.md#escape-13dd) 及「原池复现、换手复测与付费脱身」一节 L1-16 项。pool-order 与 #1653/#1663 属 fix-01。
- 基线 L1-16 `6914315e6`；分支 `fix/QA-Action-Ledger-Escape-Save-r1` → `collab/p07-l1-16-encounter-actions-r1`。认领 `7e419f0b3`，代码 `aaf806e5a`。

## 原因

1. `P07EncounterActions.escape` 成功时先改局内状态（清待战、记停留点、扣次数、记请求），`GameFlow.escape_battle` 再调 `save()` 却不看返回值，照样记录、回地图。写失败时画面已回地图，档里仍待战；之后同一请求只回放，继续游戏仍待战。
2. 旧请求分支只按请求号查到第一次结果就回放，没有核这次提交的动作、遭遇号、页版本。

## 改法

- `P07EncounterActions.snapshot/restore`：留底并放回本系统的账与停留点、待战、技能次数（uses_left/spent）。
- `GameFlow.escape_battle`：结果是留在原点时，`save()` 成功才记录、回地图；失败放回原样，返回 `{ok: false, why: "save_failed"}`，页面不动。逃跑判定的随机按这次接敌固定，原条件再交同一掷。
- `PrebattleScreen.escape_try`：`save_failed` 时逃跑键重新可按（其余失败照旧灰掉）。
- 旧请求分支：第一次记下的 act/enc/at 必须与这次的 act/enc/ver 相同才回放，否则 `stale`。只改 L1-16 自己的接入文件，不改二线的次数账（`p07_action_ledger.gd`），避免与 fix-01 的修改冲突；次数账回放入口仍只收请求号，原样重发不受影响。

## 验证

- `tests/run/test_qa_escape_save.gd` 37：免费必逃、付费溜走、按概率逃（掷数不变）三路写失败后整份放回、盘上仍待战、仍挡着再交照样失败、撤去后原样再交真正执行一次、之后回放；同号换 act / enc / ver / 换成按概率逃都过期，原样重发回放。
- `tests/ui/test_qa_escape_save_ui.gd` 11：正式流程战前屏按逃跑写失败仍在这一页、键可按；撤去后再按回地图。
- 原有套件与 7 个变异见证据。警告只剩基线 3 条。

## 待 Codex 定

写档失败时战前屏现在不给任何提示（只是没离开、键还能按）。要不要提示、说什么，请 Codex 定；本单没有新增玩家文字。

证据：`docs/reports/testing/evidence/2026-12-16-qa-escape-save-fix/`。
