# QA-Recovery-Identity 合流退回 + QA-Parcel-Box-ID + QA-Entrust-Coverage（修复线）

- 分支：`fix/QA-Parcel-Held-View`，从 `collab/p06-4-open-parcel-r2`（`1caf41a4a`）切出，PR 回该分支。
- 代码 + 测试：`b5a9bd650`。证据：[evidence/2026-12-15-qa-parcel-held-view/](evidence/2026-12-15-qa-parcel-held-view/)。

## 原因

1. **合流退回（暂缓仍能回到容器）**：读档对不上时 `finish_on_load` 记 `HELD`，但 4B 判定照样拿到凭据和容器。弹窗时的旧请求、新请求、现取请求都能判 RESTORE，进而进 LOOT，从而重复托付。
2. **QA-Parcel-Box-ID**：凭据的容器编号和 `containers()` 都读 `trip.box` 同一字段，所以中断后改了编号，两边照样相等，读档仍会补完并删掉局外那一包。

## 改动

- `P06ParcelTrip.decide`：待核这一趟在交给 4B 之前直接返回 HOLD（容器 null）。
- `receipts()` / `containers()`：待核这一趟返回空。`containers()` 改用新函数 `expected_box(run)`，按本局 id、图、包现算编号，不再抄凭据。
- `finish_on_load`：记下的编号 ≠ `expected_box` → 暂缓（`LOAD_HELD`），不删源。
- `GameFlow.open_parcel_box`：待核这一趟在 `_parcel_restore` 之前就不给。
- QA-Entrust-Coverage（只动测试）：
  - `tests/ui/test_p06_parcel_trip_ui.gd` `frame_ask` 在真按「暂不开启」前后，对照局外、局内的内存以及两份存档原文，中英各一遍。
  - `tests/run/test_p06_parcel_join.gd` `run_route_search` 的空断言已删，换成指向 frame_ask 的注释。两种开包与搜索顺序保留。

## 新测 `tests/run/test_qa_parcel_held_view.gd`（71 项）

- `run_held_view`：中断后改容器内物品状态 → 暂缓，并核对以下几项：
  - 旧、新、现取请求都不给，不进 LOOT；
  - 判定为 HOLD，不交凭据、不交容器；
  - 开启返回待核；
  - 局外原包原样（内存和盘上都是）。
  - 撤离后原包还在；下一趟只开出一份。
- `run_box_id`：
  - 错号连续两次续局都暂缓，原包在。
  - 编号正确的中断只补完一次：VIEW 判 RESTORE，再续局不会重复补完。
- `run_live_box_id`：不中断时改错编号 → 4B 判「凭据指的容器不在」；改回编号后给看。
- `run_emptied`：合法取空的容器读档后仍判 RESTORE，容器是空的，不补发。

## 结果（`b5a9bd650`）

| 命令 | 结果 |
|---|---|
| `test_p06`（7 run + 3 ui 套件） | 737 项通过，exit 0 |
| `test_qa_` | 243 项通过（含新套件 71 项），exit 0 |
| `tools/check_scripts.gd` | 1378 个脚本，无解析错误 |
| `tools/warnings.sh` | 0 条 |

字体字表检查无缺字。

## 反证

- **撤掉修复**（恢复父版两个文件的行为），新套件 24/71 失败，见 [mutation_no_fix.txt](evidence/2026-12-15-qa-parcel-held-view/mutation_no_fix.txt)。失败项包括：
  - 旧请求进容器；
  - 错号不暂缓且删源；
  - 不中断时错号仍给看。
- **「暂不开启」三种坏法**（[mut_cancel.py](evidence/2026-12-15-qa-parcel-held-view/mut_cancel.py)），每种都在中英各失败 1 项：
  - 误扣资金 → 「局外不动」失败；
  - 只往局内档错写 → 「局内存档不动」失败；
  - 只往局外档错写 → 「局外存档不动」失败。

## 未做（待统一验证）

- 全量没有跑，留给合流后的最终候选统一跑。
- QA-Entrust-Coverage 其余的补验项（拆堆分路、真实切槽、跨章等）属于检验线，本次没碰。
