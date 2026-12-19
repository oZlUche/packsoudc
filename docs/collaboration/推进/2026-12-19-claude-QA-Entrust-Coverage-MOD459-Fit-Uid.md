# QA-Entrust-Coverage · MOD-459 容量试算不占正式编号 r1 修复简报（fix-05）

2026-12-19 · [派单「MOD-453、459 请检验线按原分工去重后分别派修」第 2 项](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Entrust-Coverage.md)（main a493b41c，检验 [#2462](https://github.com/oZlUche/packsoudc/pull/2462)）· [认领记录](../qa/工作中/fix-05/QA-Entrust-Coverage-MOD459-Fit-Uid-r1.md) · 分支 `fix/QA-Entrust-Coverage-MOD459-Fit-Uid-r1` → PR 目标原宿主 `collab/mod-459-quantity-fit-r1`（[#2453](https://github.com/oZlUche/packsoudc/pull/2453)，勿合并）· 基线 `13288daee`

## 1. 原因

`GridInventory.room_for` 在格子副本上逐件试放，每件用 `ItemInstance.create(def, 0)` 造出来再把编号改成试算号。`create` 已把全局正式计数加 1，于是查看一次数量（集市按数量买的 `Market.qty_limits` → `Warehouse.room_for`）消耗 n 个正式号；之后真建的物品编号整体后移，以编号作种子的成长抽选（`GrowthProfile.pick_bonuses`）同种子结果改变。

## 2. 修法

只改 `room_for`：试算件改由 `ItemInstance._make(def, 0, ROOM_UID_BASE + n)` 直接造，不经计数。试算号段不变；不回拨全局计数，不改成长算法、正式编号布局、实购取号（`buy_listed_n` 照旧按实际创建取号）。人工插入的预览件与试算号段相撞另列边界，不做号段迁移。代码 `517170499`。

宿主核查模块（`core/run/mod_459/mod459_fit.gd`、`tests/run/test_mod_459_fit.gd`、`tools/mod_459_quantity_fit.gd`）原把「每试一件推进一个正式号」当一致条件，即本缺陷；随修复把这三处期望改为推进 0（`8ff371f54`），其余核查不动。

## 3. 测试（新 `tests/run/test_qa_mod459_fit_uid.gd`，46 项）

- 隔离（4×3 棋盘，两格件）：未查看、限 3、放满（6）、末次失败（角上占一格，5 件后第 6 件失败）、准入拒绝（only_tags food，0）、重复查看三次。每组：查看后正式计数与棋盘不变；下一正式号与同种子成长抽选同未查看组；随后实放件数 = 试算，实放按实际创建取号（放不下那一件也计）。
- 集市入口：`Market.qty_limits` 查看三次（含只看不买）正式计数不变，容量 6；下一号与抽选同未查看；随后实购 6 件 = 查看容量，按实际创建取号；买满再看为 0。

## 4. 自测

见 [tests.txt](../../reports/testing/evidence/2026-12-19-qa-mod459-fit-uid/tests.txt)。

## 5. 交接

- 未测：集市界面实窗点按；`buy_listed_n` 正式摊货单（需摊位与货单数据，本单用同一取号方式直接放入代替）。
- 人工预览件碰号（检验线 bags.txt preview 组）按派单另列，未改。
- 接收人：检验线独立复测。
