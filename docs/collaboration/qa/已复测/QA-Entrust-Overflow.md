# QA-Entrust-Overflow · 撤离成功后丢失已托付物

**已定向复测通过** · [#1411 · 2cd706e4e](https://github.com/oZlUche/packsoudc/pull/1411#issuecomment-7735552930)，[实测及限制](../../../reports/testing/2026-12-15-qa-entrust-fix.md)。仅限修复分支，以下为原单。

严重，待 Claude 修复线程认领。已通知主 Codex 暂停仓库与带回棋盘均满时的托付入账放行。[远程](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733883530)及[关闭试验的普通入口](https://github.com/oZlUche/packsoudc/pull/1394#issuecomment-7733912044)共用本单。其他路线并行。

**构建与归因**　collab/p06-1-entrust #1394，实测 78a9468ad，cdf7e8a84 运行时代码未变。[基线 34fcd2120](https://github.com/oZlUche/packsoudc/blob/34fcd2120/core/meta/meta_state.gd#L453-L472) 已有相同丢弃逻辑，归历史结算路径，信使新增触达入口。旧基线未独立运行。按 [P06 C10](../../推进/P06.md) 核对已确认托付和仓满再领，不将未提交的待领功能单独报错。

1. 按[报告](../../../reports/testing/2026-12-15-qa-overflow.md)建隔离档，种子 1005。给仓库以 allocate_uid 放 80 块燧石直到无空格并保存。走到免费撤离点 22，关闭试验时 open_safe、transfer_auto、close_safe 托付棋盘 UID 3 shortsword。远程对照打开试验，装备信使背囊，出发后即预览并确认同一件，再填仓、到点。
2. 用燧石填尽棋盘余位，普通 13 件、远程 17 件。保存后重建 GameFlow 并 continue_run，确认保险箱实物和封存仍在。成功撤离，finish_result 后 store_all，重读。卖掉仓库 80 件燧石，重复收取和重读两轮。
3. 预期托付物在可恢复待领或仓库中恰好一份，腾位后可领一次。实际两组均显示 entrusted，safe_items 有 1 件，入账日志明确丢弃，三次读盘均无该定义。腾位售得 160 金，无该物出售记录。仓空同路线正常入库。见[普通](../../../reports/testing/evidence/2026-12-15-qa-overflow/ordinary2.txt)与[远程](../../../reports/testing/evidence/2026-12-15-qa-overflow/bag2.txt)。

**定位与验收**　[MetaState.absorb](https://github.com/oZlUche/packsoudc/blob/78a9468ad/core/meta/meta_state.gd#L453-L472) 在两处放置均失败后只输出警告。请按既定归属顺序持久保留未入账实物，核对结算清单与落盘，包含原身份、数量和附魔。覆盖两入口、成功及战败、单满与双满、写失败重试、腾位前后重启和重复领取，验证图鉴、资金和物品仅记一次。修复 PR、SHA、独立复测待填。
