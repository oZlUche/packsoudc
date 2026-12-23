# COLLECTOR-05 · 持金流六张牌 · fix-02 认领

- 卡片：[内容第十二批](../../发布/2026-12-23-内容第十二批.md)；设计：[收藏家](../../../../plans/2026-12-19-collector.md)
- 线程：fix-02 · 认领 2026-12-23T20:35Z
- 基线：#3102 分支 collab/collector-04-r1 并入 main → 唯一分支 `collab/collector-05-r1` → PR 指向 main（合并归整合线程）
- 写入范围：持金规则（新文件 `core/run/roles/collector_wealth.gd`）、开战结算、六张牌数据、战前屏的投入选择、对应测试
- 与 COLLECTOR-07（修复五线）共用的文件只追加

## 交付（2026-12-23）

- 规则与账本：`core/run/roles/collector_wealth.gd`（账本存 `RunState.exhibit["ledger"]`，由钱包流水的理由喂）
- 开战结算：`core/battle/exhibit_battle.gd` 的 `_open_wealth`；真正扣钱在 `RunState` 的 `before_battle`
- 界面：战前屏的【一掷千金】键和两行小字
- 给后面的卡：绕行用钱包理由 `detour`，投资用 `collector_invest`，会自动进账本
- 自测：[报告](../../../../reports/testing/2026-12-23-collector-05.md)
