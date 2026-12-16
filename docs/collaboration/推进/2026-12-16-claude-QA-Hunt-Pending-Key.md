# QA-Hunt-Pending-Key · 战前定好的分标读档后丢掉（修复线）

- 来源：一线（claude-1）12-16 报 L1-03 已交卡的小缺陷，归修复线。没有单独的 QA 记录，编号按本简报。
- 分支：`fix/QA-Hunt-Pending-Key`，从一线 `collab/p07-l1-03-hunt-run-r1` 当前头 `57b1586ef`（可测 `4075f86cc`）切出，PR 回该分支。不改一线开发分支。
- 代码 + 测试：`08957b722`。
- 证据：[evidence/2026-12-16-qa-hunt-pending-key/](evidence/2026-12-16-qa-hunt-pending-key/)。

## 原因

`P07HuntRun.pending_key` 用 `hash(JSON.stringify(pending_battle.content))` 认「这一场」。存读后 `content` 里的整数变成浮点（`1` → `1.0`），`stringify` 结果不同，标识变了。战前已确认的分标存档重开后 `plan_now` 认不出，开战时 `arm` 当成「换了对手」清掉。只会丢，不会误用到别的对手。

## 改动

`core/run/p07/p07_hunt_run.gd` `pending_key`：先把对手内容按存读同样走一遍 JSON（`JSON.parse_string(JSON.stringify(content))`），再 `stringify` 取哈希。存前、存读一次、存读两次算出同一个标识。旧档里已经存下的 `plan.battle` 是旧算法的串，读档后对不上，按「这一场没定」处理（同修复前），不迁移。

一线 L1-05 的 `P07SunRun.pending_key` 已用同样的规范化，两边一致。

## 测试

新测 `tests/run/test_qa_hunt_pending_key.gd`：在种子 38 / 143 / … 里找第一张有能分标对手的图，对手内容另加一个整数字段（保证读档后有浮点，不靠种子碰巧），确认副目标后：

- 存读后对手内容里那个整数是浮点（前提）。
- 存前存后同一场的标识一样；读档后已定的分标还在；读档后开战照样锁定。
- 存读两次还在。
- 读档后换了对手：`plan_now` 为空，`arm` 清掉。

| 情况 | 结果 |
|---|---|
| 修复前（`p07_hunt_run.gd` 还原） | 4 / 8 失败（[before_fix.txt](evidence/2026-12-16-qa-hunt-pending-key/before_fix.txt)） |
| 修复后：新测；`tests/run_tests.gd -- hunt` | 8 条；2599 条通过（[suites_after.txt](evidence/2026-12-16-qa-hunt-pending-key/suites_after.txt)） |

`tools/check_scripts.gd` 无解析错误，`tools/warnings.sh` 除基线 field_kit 外 0 条，字表无缺字。

## 未做

- 没跑全量；界面没变，没出截图。
- 我的 `fix/QA-Hunt-Split`（#1536）和 `fix/QA-Hunt-Split-events`（#1544）也改了 `p07_hunt_run.gd`。和 #1544 做过 `git merge-tree` 试合：代码自动合并，只有 `development.md` 末尾两条指针冲突，两条都留即可。合并后没跑测试。
