# 返修第 4 批：Wait-Stats、Refresh-Legacy（两轮）、Fill-Stale、Transfer-Session / Owner / Data / Confirm

修复线程，2026-12-15。各线逐级合并：刷新 `collab/p05-4-refresh` → 补槽 `collab/p05-5-fill` → 转移 `collab/p05-6-transfer`。

| 单 | 分支 | 代码 | 改坏证据 |
| --- | --- | --- | --- |
| QA-Wait-Stats | 刷新 | `48d6cd906` | `evidence/2026-12-15-qa-wait-stats/stats_after.json` |
| QA-Refresh-Legacy（无 key 旧档） | 刷新 | `f3b18945e` | `evidence/…/mutation_legacy_nokey_5e2d9d93c.txt` |
| QA-Refresh-Legacy（复测退回 f3b18945e） | 刷新 | `88ee29a67` + `9d181149b`（注释换字） | `evidence/2026-12-15-qa-refresh-legacy/mutation_proof_f3b18945e.txt`（18 项失败） |
| QA-Fill-Stale（复测退回） | 补槽 | `7e9b87f5f`（已复测通过） | `evidence/2026-12-15-qa-fill/mutation_stale_counters_only.txt` |
| QA-Transfer-Session | 转移 | `9da072e6c` + `831ae43bb` | `evidence/2026-12-15-qa-transfer/mutation_no_session.txt`、`mutation_persisted_save_id.txt`（12 项失败） |
| QA-Transfer-Owner / Data | 转移 | `72f063ff9` | `evidence/2026-12-15-qa-transfer/mutation_owner_data.txt`（27 项失败） |
| QA-Transfer-Confirm | 转移 | `dc7f86f76` | 新文字键，旧代码无此行 |

## QA-Wait-Stats

`run_tests` 的 `_invoke` 拆成 `_start` / `_settle`：`wait_` 用例等真实帧跑完（或超时）后才结算到方法名下；报告前核对各套件断言和 = 总数，不等记「未覆盖」。

## QA-Refresh-Legacy

- 第一轮（`f3b18945e`）：待选没有 key、原件整数凭据唯一且等于待选操作号时，不再直接拒绝。
- 第二轮（`88ee29a67`，按 #1387 裁决）：无 key 旧档还要 `_legacy_proven` 独立证据，缺一项就只许留旧：
  - 整数凭据 = 待选操作号 = 存档加工总数，且为正；
  - 不看凭据和待选编号，按定义 + 完整付费后快照（来源、锁位、词条）在仓库各页筛，只能筛出一件，且就是待选那件，编号在仓库里唯一；
  - 已付记录 `paid` 在、为整数、不为负、不全为零。沿用已存的新条，不按现价重算。
- 新测 `run_pending_legacy_proof`：同快照克隆 B、移挂改指 B、删已付、已付为负、凭据缺失、空报价键 → 换新拒绝零变化，留旧收尾，A 仍是原条，920 / 960 不退不扣；唯一匹配时把刷新费率改成 999 再挡写入：写失败零变化，重试换新得到已存新条，920 / 960、操作号 1；重放没有待选，重进只结清一次。原有双件冲突负例不动。

## QA-Fill-Stale

`AffixFill.done_on_item`：计数前进了，还要报价那件实物同定义、现有词条 = 报价快照 + 末尾一条加工来源，才说「做过了」；否则中性的「情况变了」。已在 `7e9b87f5f` 复测通过。

## QA-Transfer-Session

- 第一版（`9da072e6c`）的报价标识随档保存，复测发现同一 GameFlow 里 `load_slot` 换档后再切回（1→2→1）还能用旧报价。
- 现在（`831ae43bb`）：`MetaState.save_id` 只在内存，不写存档；每次读档都是新的 MetaState，标识重新随机。换档、重读同一档、1→2→1 后，旧报价一律 `transfer.other_save`（「报价已经过期（换过存档或重新读过档），重新看一次报价」），在扣款、移走来源之前返回。
- 测试：`run_session` 改为重读 A 后旧报价过期、重新报价照常成、只扣一次；`run_shields` 重进后重交原请求 = 过期，同一次读档里重交 = 已经做过；新增 `run_slot_switch`（SaveSlots 两位、同一 GameFlow：档 1 报价 → load_slot(2) 提交拒绝，档 2 零变化、磁盘不动；再 load_slot(1) 提交也拒绝，档 1 零变化、磁盘不动；重新报价成，扣一次；档 2 磁盘始终 1000）。

## QA-Transfer-Owner

`MetaState.uid_count(uid)`：仓库各页、局外棋盘、待领奖励、食堂仓库与锅里这个编号一共几件。`AffixTransfer.pair_why`（报价和提交都走）要求目标、来源各自恰好 1 件，否则 `transfer.owner`。测试 `run_owner`：来源同号在局外棋盘、来源同号在仓库第二页、目标同号在仓库第二页，内存里和存读后都拒绝，零变化，两件都还在。

## QA-Transfer-Data

`AffixTransfer.target_why`：消耗来源之前核目标本身。条数 ≤ 加工容量；编号不重复；加工池里的条（含要换掉的原条）值 = 规则值。不合规时报 `transfer.target_bad`。测试 `run_target_data`（存读后）：目标原条贴边 99、目标多一条重复格挡 +1、目标其余条格挡 99 → 拒绝，不扣，来源还在；来源选中条 99 照旧 `transfer.bad_value`。

## QA-Transfer-Confirm

`TransferBox`：最终确认区紧挨按键上方加一行「保留：鸢盾，仓库第 1 页 (x, y)；整件消耗：钢圆盾，仓库第 p 页 (x, y)」（`transfer.who`）。预览时这一行替换原来不带位置的身份行。来源列表的位置文字改用同一个 `where_of`。测试：
- `frame_transfer_flow`：身份行就在最终键正上方。
- `frame_transfer_fit`：中英三档下身份行也在可视区。
- 新增 `frame_transfer_who`：两面同名同条钢圆盾分处第 1、2 页，依次选 A、选 B、再选 A，每次取消后改选，确认区只写所选那面；最后选第 2 页那面并确认，消失的正是它。
- 新增 `wait_transfer_who_frames`：1600×1000 真实帧，中英 × 小中大，查看消耗后第 12、30 帧，身份行、费用、提示、取消、确认都在视口里。

## 测试

| 命令 | 结果 |
| --- | --- |
| `-- /test_p05_refresh`（`88ee29a67`） | 676 通过，EXIT 0 |
| `-- /test_p05_transfer`（`dc7f86f76`） | 409 通过，EXIT 0 |
| `bash tools/warnings.sh`（`dc7f86f76`） | 共 0 条 |
| `PACKSDC_TEST_STATS=… bash tools/test.sh --full`（转移线 `dc7f86f76`） | 64150 项中 4 项失败，全是 168 字集覆盖：`88ee29a67` 的注释用了字集外的「洽」。`9d181149b` 换字后单跑 `test_fonts_168` 42 项通过、EXIT 0，没有重跑全量。其余 64146 项通过，SCRIPT ERROR 0 |

## 未处理

刷新、补槽的报价没有读档标识。同类跨档问题要不要一并封堵，请裁决（本批只报了转移）。

## 待统一验证

转移确认区多了一行身份文字，要真人看一眼中英文三档下的观感。
