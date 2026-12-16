# 返修第 5 批：Process-Session、Refresh-Legacy（跨容器）、Transfer-Data（复测退回）、Selector-Blank

修复线程，2026-12-15。各线逐级合并：刷新 → 补槽 → 转移。遗失筛选另走修复分支。

| 单 | 分支 | 代码 | 改坏证据 |
| --- | --- | --- | --- |
| QA-Process-Session（刷新） | 刷新 `collab/p05-4-refresh` | `496a712a8` + `5b17cac53` | `evidence/2026-12-15-qa-process-session/mutation_refresh_9d181149b.txt`（11 项失败，含下一行的跨容器用例） |
| QA-Refresh-Legacy（跨容器） | 刷新 | `496a712a8` | 同上 |
| QA-Process-Session（补槽） | 补槽 `collab/p05-5-fill` | `568a1817c` | `evidence/2026-12-15-qa-process-session/mutation_fill.txt`（8 项失败） |
| QA-Transfer-Data（复测退回） | 转移 `collab/p05-6-transfer` | `f512305f1` | `evidence/2026-12-15-qa-transfer/mutation_data_2_a60b4a2d9.txt`（15 项失败） |
| QA-Selector-Blank | PR #1402，`fix/QA-Selector-Blank` → `collab/p06-3a-selector-r1` | `f263125d3` | 那条分支上 `evidence/2026-12-15-qa-selector-blank/mutation_557edd023.txt`（24 项失败） |

## QA-Process-Session

- 原因：读档标识只加进了转移报价，刷新和补槽的报价没有。两份存档里同编号、同快照的物品，在档 1 取的报价拿到档 2，甚至 1→2→1 切回来，都还能付款。
- 改法：
  - `MetaState.save_id`、`session_id()` 和 `uid_count()` 挪到刷新线（只在内存，不存盘），转移线不再重复定义。
  - 刷新报价、补槽报价的最后一段都改为 `sid:<这次读档的标识>`。
  - `AffixRefresh.foreign(meta, quote)` 判断报价是否带着别的读档标识。是的话，扣款前返回 `process.expired`（「报价已经过期（换过存档或重新读过档），重新看一次报价」）。
  - 不带标识的乱码仍按「情况变了」处理。刷新里「还有待选」的提示优先。补槽里已经落在那件上的那次，仍然提示「已经做过」。
- 测试：
  - `test_p05_refresh.run_process_session` 和 `test_p05_fill.run_process_session`：同一个 GameFlow、两个存档位，各放同编号的金杖或真料蓝装（1000/1000）。档 1 取报价后，load_slot(2) 直接提交、1→2→1 再提交，都过期，两档零变化、磁盘不动。回到档 1 重新报价照常成交，扣一次。档 2 磁盘始终是 1000。
  - QA-Fill-Stale 的反例（只补了 B、读档后交 A 的旧报价）改为期待中性的「报价过期」，同样不说已经做过。

## QA-Refresh-Legacy（跨容器）

`_legacy_proven` 另加一条：`meta.uid_count(inst.uid) == 1`。仓库各页、局外棋盘、待领奖励和食堂里，都不能再有同编号的另一件。新加的「棋盘同号副本」用例只能留旧，A 仍是原条，920/960。对照用例 `run_pending_legacy_board_other` 把棋盘副本换成别的编号，原件照常换新、只结清一次。

## QA-Transfer-Data（复测退回）

上一版只核了目标。现在 `target_why` 目标、来源都用，并多核一条：编号必须在规则表 `candidates` 里（池外的合法专属条只认编号、不核值）。来源整件的检查排在「选中条值不合规」（`transfer.bad_value`）之后，返回 `transfer.source_data`。

`run_target_data` 新增以下样本，存读后都拒绝，不扣、来源还在：
- 目标第 1 条编号未知；
- 来源未选中条格挡 99；
- 来源未选中条编号未知；
- 来源重复留白；
- 来源两槽三条。

小数值 1.5 读档时会被转成整数，检验线已撤回这条归因，本批没有改动。

## QA-Selector-Blank

`P06LossSelector._valid` 对 `def_id` 和 `eligible_ids` 先去两端空白，为空就返回 `invalid`；已有行囊时仍是 `pending` 优先。详见那条分支上的 `docs/collaboration/推进/2026-12-15-claude-QA-Selector-Blank.md`。

## 测试

| 命令 | 结果 |
| --- | --- |
| `-- /test_p05_refresh`（`5b17cac53`） | 700 通过 |
| `-- p05_`（补槽线 `568a1817c`） | 3732 通过，24 套件 |
| `-- /test_p05_transfer`（`f512305f1`） | 429 通过 |
| `-- p06_loss_selector`（`f263125d3`） | 236 通过 |
| `bash tools/test.sh --full`（转移线 `f512305f1`） | 64206 项断言、464 套件通过，SCRIPT ERROR 0，EXIT 0 |

## 未处理

QA-Earth-Isolation 先由排查 Codex 跑前后对照，有差异再接。

## 待统一验证

刷新、补槽、转移的界面里，旧报价过期时会显示新提示文字，需要真人看一眼。
