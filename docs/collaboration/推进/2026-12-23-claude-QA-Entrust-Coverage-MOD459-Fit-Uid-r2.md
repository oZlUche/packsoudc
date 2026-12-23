# QA-Entrust-Coverage · MOD-459 容量试算不占正式编号 r2（交件纠偏）修复简报（fix-05）

2026-12-23 · [纠偏派单 #qa478](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa478) · 原单 #main471 · [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-MOD459-Fit-Uid-r2.md) · 分支 `fix/QA-Entrust-Coverage-MOD459-Fit-Uid-r2` → PR 目标 `collab/mod-10-settle-r1`（[#1838](https://github.com/oZlUche/packsoudc/pull/1838)，勿合并）· 基线 `32052fc55` · 旧交件 [#2473](https://github.com/oZlUche/packsoudc/pull/2473)（误指向开发核查 #2453，保留不动）

## 1. 纠偏

r1 把修复投到了开发核查分支 `collab/mod-459-quantity-fit-r1`，并改了核查模块、测试和工具的期望。本轮从 #1838 最新头另起分支，只 cherry-pick r1 的代码提交 `517170499`（room_for 一行 + 专项测试），不带核查文件、不带 r1 对核查期望的改动（`8ff371f54`）。宿主不含 mod_459 核查模块，无需回归改期望。

## 2. 原因

`GridInventory.room_for` 每试放一件先 `ItemInstance.create` 再改成试算号，`create` 已推进全局正式计数；查看数量（`Market.qty_limits` → `Warehouse.room_for`）消耗正式号，之后编号后移，以编号作种子的成长抽选同种子结果改变。

## 3. 修法

试算件改由 `ItemInstance._make(def, 0, ROOM_UID_BASE + n)` 直接造，不经计数。试算号段不变，不回拨全局计数，不改成长算法、正式编号布局或实购取号。人工预览件与试算号段相撞另列边界，未改。

## 4. 测试（`tests/run/test_qa_mod459_fit_uid.gd`，46 项）

- 隔离（4×3，两格件）：未查看、限 3、放满、末次失败、准入拒绝、重复查看；查看后正式计数与棋盘不变，下一正式号与同种子成长抽选同未查看组，实放件数 = 试算，实放按实际创建取号。
- 集市入口：`Market.qty_limits` 查看三次（含取消）计数不变，容量 6；下一号与抽选同未查看；随后实购 6 件 = 查看容量，按实际创建取号；买满再看 0。

## 5. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-23-qa-mod459-fit-uid-r2/tests.txt)。

## 6. 交接

- 未测：集市实窗点按；`buy_listed_n` 正式摊货单。
- 接收人：检验线按干净交付头独立复测。
