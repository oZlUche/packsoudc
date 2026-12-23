# COLLECTOR-03 · 私人商店、护卫与医生 · fix-02 认领

- 卡片：[内容第五批](../../发布/2026-12-23-内容第五批.md#collector-03)；设计：[收藏家](../../../../plans/2026-12-19-collector.md)「钱花在哪里」
- 线程：fix-02 · 认领 2026-12-23T18:18Z
- 基线：COLLECTOR-02 分支（#3052）+ 最新 main + ROLE-ACTIONS-01 分支（#3061）（e0b8499cf）→ 唯一分支 `collab/collector-03-r1` → PR 指向 main（两者进 main 后再并一次；合并归整合线程）
- 写入范围：「角色操作」里的【私人商店】入口、随行商人会话与存档、服务页（雇佣护卫、私人医生）、对应测试

## 交付（2026-12-23）

- 代码：`core/run/roles/private_shop.gd`（随行商人、服务页、护卫编译与一战后失效、读档占号）；`ShopSession.private / service_rows / buy_service / restock_free`（刷新拆出 `_swap_goods`）；`NodeEvents.open_private_shop / depth_at`；`GameFlow.open_private_shop`（地图、战前准备屏）；`exhibit_battle.guard` 护卫；地图「角色操作」与战前屏【私人商店】键；商店屏【服务】页
- 存档：`exhibit.merchant`（商人那块不在图上的点的内容、种子、图）与 `exhibit.escort`
- 字体：字集补「佣」，重切四个子集
- 自测：[报告](../../../../reports/testing/2026-12-23-collector-03.md)；新套件 91 + 15 全过；截图发现收藏家 8 行棋盘把商店【成交】顶出屏幕，已修；`/tests/run/ /tests/inventory/` 与 `/tests/battle/ /tests/meta/ /tests/ui/` 两路只剩字体缺「佣」（已补，重跑通过）和原有的 F5c 英文说明；警告 0；内容检查一致
- 未做：卡片列出的专人运输、临时仓储、收买情报、清场、私人拍卖会、投资和专属牌
