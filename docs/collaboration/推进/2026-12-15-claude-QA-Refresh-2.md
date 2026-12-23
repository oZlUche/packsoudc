# QA-Refresh-Pending / QA-Refresh-Warn 复测退回返修

- 来源：#1375 评论 7727711507、7727729797；main `qa/未解决区/QA-Refresh-Pending.md`、`QA-Refresh-Warn.md` 末尾「12 月 15 日」两节（beafe56b2）。
- 分支：直接推 `collab/p05-4-refresh`。代码 `0fd8cf5e9` + `7bc29086e`；候选 SHA = `7bc29086e`（开发页同一个）。Quote 未动，等检验线结论。

## QA-Refresh-Pending：同词条双件的身份

原因：待选只靠 uid + 词条快照认目标；读档对账先按待选 uid 挪保护，原始证据随之丢失。两根相同金杖（B 先刷第 3 位留旧、已锁 2；A 再付费刷第 3 位）快照一样，把待选 uid 改成 B 后换新写进 B，A 还能卖。

改法：
- 付费凭据绑在实物上：`submit` 在目标 `state.process_hold` 写 `{op, key}`（操作号 + 付费时完整报价）。
- 先核身份：`pending_why` 要求待选 uid 指向的那件身上凭据与待选 op、key 完全一致（再核快照与记录自洽），否则 `refresh.pending_bad`，只许安全留旧。
- `reconcile`（读档对账）：有待选时一件都不动（不补挂、不挪、不摘）；没有待选才清残留保护。所以真正付费的那件在收尾前一直受保护、卖不掉。
- 留旧收尾：清待选、摘掉所有件上的待选保护；两件词条、永久锁位、余额不动，不退费不重扣。写失败撤回恢复待选和所有件上的保护。

## QA-Refresh-Warn：布局完成后再定位

原因：选位后只 `call_deferred` 滚一次，那时确认区还没排完、滚动范围是旧的。

改法：
- 确认区 / 付款行 `resized`、滚动条范围 `changed` 时定位（`ensure_control_visible`），不固定等帧、不每帧滚。
- 每次选位一个代号；换页、取消、切语言、换件、关窗后旧回调作废。
- 提示仍在付款键之前；同步用例 `frame_refresh_warn_visible` 及其负例保留。

运行器：新增 `wait_*(t, root)` 真实帧用例，所有套件跑完后逐个跑（`TestCase.hold / release`，每个最多 600 帧，超时记「未覆盖」），不和别的套件抢语言、字号。

## 测试

- `test_p05_refresh.run_pending_hold`：A 在前 / B 在前两种仓库顺序 ×（对照 + 待选改指 B / A 的凭据被删 / 凭据操作号改 8）。对照只有 A 能换新；改坏后读档不给 B 补挂保护、判冲突、换新拒绝两件零变化、付费的 A 卖不掉（删凭据那组除外：A 已无保护）、留旧写失败撤回原样、留旧后 840 金 / 920 尘 / 操作号 2、两件都不挂保护、两件词条停在提交前、磁盘一致。原有费率变化、重复提交、写失败用例保留。
- `tests/ui/test_p05_refresh_ui.wait_refresh_warn_frames`：窗口 1600×1000，建屏选件后等 6 帧，pressed 第 3 位，第 12、30 帧读滚动视口；不调 `_settle` / `reveal`、不改滚动值。中英 × 大中小：费用、完整提示、付款键都整块在视口里，只看报价不扣；英文大号再用真实鼠标点付款键，扣 80 金 40 尘一次。切语言（选位后第 2 帧切中文重画）、同帧选位又取消（旧回调不滚）、取消重选：第 12、30 帧都可见，没预扣、没提交。读数打印为 `[WARN-FRAMES]` 行。
- 修后读数：`docs/reports/testing/evidence/2026-12-15-qa-refresh/warn_frames_after.txt`（英文大号第 12 帧滚动 111 / 400，付款键顶 812.5，视口底 893.2）。
- 修前对照：只留 `call_deferred` 一次 → 11 项失败，英文大号第 12 帧滚动 0、付款键顶 923.5（`mutation_warn_deferred_only.txt`，与检验线实测一致）；凭据换回 `4e677a130` 版 → 58 项失败（`mutation_hold_4e677a130.txt`）。
- 图形后端：headless（`--headless`，无渲染，布局与输入照常走）。

| 命令 | 结果 |
| --- | --- |
| `godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_refresh`（两套件） | 530 通过，EXIT 0 |
| `bash tools/test.sh --full`（`7bc29086e`） | 63185 项 / 460 套件全过，未覆盖 0，SCRIPT ERROR 0，警告门 0，EXIT 0 |
| `bash tools/warnings.sh` | 共 0 条，EXIT 0 |

## 待统一验证

真机（有渲染后端）英文大字号点刷新后的滚动手感；没上真机，待统一验证。
