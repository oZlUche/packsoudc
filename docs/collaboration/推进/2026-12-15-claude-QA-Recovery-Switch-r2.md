# QA-Recovery-Switch r2 · 已卖原件的旧档不再迁成能领的包（修复线）

记录 [QA-Recovery-Switch](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Recovery-Switch.md) r2 严重 · 主线裁定 [#1454 7744414877](https://github.com/oZlUche/packsoudc/pull/1454#issuecomment-7744414877) · 候选 `collab/p06-3-map-parcels-r2` `94b846a8d`（代码 `d0d26b5ef`）· 修复分支 `fix/QA-Recovery-Switch-r2` → `collab/p06-3-map-parcels-r2`。

## 原因

`P06MapParcels.migrate_legacy` 只看状态：`waiting`，或 `active` 且没有局号，就迁成那张图的包。第一轮旧版有已知毛病：原件放出来、被捡走卖掉后，记录会误退回 `waiting`，余次少一、已扣一趟。所以状态和余次都证明不了原件没被取走。QA 实档里那把大魔导杖就这样进了 r2 包，存过盘后再读仍在。

## 改了什么（只动 `core/run/p06/map_parcels.gd`）

- **能迁的**：`legacy_never_placed(raw)`，只认能证明从没放到地图上的两种。
  - 没有任何追索窗口字段（`remaining` / `active_run` / `charged_runs`），即 P06-3 第一版，状态 `waiting` 或 `active`。
  - `waiting`、`charged_runs` 是空数组、`active_run` 为空、`remaining` 等于 `chances`（整数、至少 1）。第一轮的放置和扣次在同一次出发存档里提交，没扣过就没放出过。
- **证明不了的**：原样进 `parcel_history`。不能开、不补发、不扣回已得收益、不挡新包，也不占独一。
  - `legacy_unproven`：扣过趟次、余次对不上、`waiting` 带局号、字段残缺或类型不对、`active` 有窗口字段但没局号。
  - `legacy_active`：指向某一局，包括正在进行的和已结算的残留。那一局的原件优先，这份不迁。
  - `legacy_recovered` / `legacy_expired` 等终态保持原样。新增 `legacy_seen`：同键已经在某个包或历史里，不再发。
- **修复前候选版已迁入、存过盘的同类包**：`legacy_unchecked(p)` 读档时认出来，整包隔离进历史，原因 `legacy_unchecked`。
  - 认法：r2 每件进包都走 `clean_item`，清掉 `earth_stone`、`temp_layer`、`run_in`、`basis`，置入序号归 0。包里还带这些键或序号不是 0，就只可能是 `d0d26b5ef` 把旧行囊原样搬进来的。
  - 原来的趟次记录已经没了，按裁定一律当作证明不了。
- **合法迁移**：那一件也走 `clean_item`，所以迁过去的包读回不会被误认成候选版迁入。原始旧记录另记一条 `legacy_migrated` 进历史，用来核账，不能开。
- `entry_of` 的清理抽成 `clean_item`，行为不变。

## 测试

新套件 `tests/run/test_qa_recovery_switch_r2.gd`，共 111 项，每组都存三遍读三遍并逐字节对比。

| 组 | 内容 |
|---|---|
| `run_real_sold` | QA 报告原样的售后旧档（`waiting` 余 2、已扣一趟，局外 260）：没有包，历史一条 `legacy_unproven` 且原始记录逐字留着，资金 260 不动，哪里都没有大魔导杖，不占独一 |
| `run_candidate_migrated` | QA 报告原样的 `d0d26b5ef` 迁入包：隔离为 `legacy_unchecked`，原包逐字留着，不补发。B 图正常新包照常能开 |
| `run_legit_untaken` | 三种合法未取（窗口字段齐全的 `waiting`、第一版 `active`、无窗口字段的 `waiting`）：迁到原图一包，清掉局内键和序号，历史一条 `legacy_migrated`。磁盘旧档没存回又读一次，仍是一包一件 |
| `run_unproven` | 9 种处置不明（见上），都不迁，资金不动 |
| `run_in_run_original` | 旧记录 `active` 指向正在进行的这一局、原件已落在这局地上。读档隔离旧记录，这局战败后原件按这局的键进包，全程只有一件，存读后不变 |
| `run_same_map` | 原图已有更晚的包时，合法旧记录不覆盖（`legacy_superseded`）。旧记录在 B 图、A 图另有新包时，两图各一包。同键已在包里时为 `legacy_seen`，不再发 |

| 命令 | 结果 |
|---|---|
| 导入 / `tools/check_scripts.gd` | 退出 0 / 1366 个脚本无解析错误 |
| `-- test_qa_recovery_switch_r2` | 111 通过 |
| 变异：去掉未放出证明和候选版识别 | 17 项失败，售后旧档又迁成包，候选版迁入包可开。见 [mutation_no_proof.txt](evidence/2026-12-15-qa-recovery-switch-r2/mutation_no_proof.txt) |
| `-- test_p06`（5 个套件）/ `test_p06_parcel_ledger` | 341 / 28 通过 |
| `tools/warnings.sh` | 除 bake.gd 旧 3 条外 0 条 |

`test_p06_map_parcels.run_save` 改了一条断言：合法迁移后历史从 0 条变为 1 条 `legacy_migrated`。

## 留给主 Codex 与排查线

- **候选版迁入的合法未取包也一起隔离了**：`d0d26b5ef` 迁移时丢掉了趟次记录，这类包和售后迁入的分不出来，按裁定一律隔离。只影响用未合并候选版打开过的存档。若主线要放行，需另定依据。
- **认不出的个例**：候选版迁入的包，若那一件原本就没有局内键、置入序号又是 0，读档认不出来，会照常能开。实档里的大魔导杖带 `run_in` 和 `basis`、序号 7，能认出。从仓库带进或局内放进背包的件都会有序号，所以这种情况很少。
- 未测：开包界面（P06-4 r2 二线）、真实行走、跨版本连续存读，由排查线补验。
