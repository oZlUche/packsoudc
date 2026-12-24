# KIT-03 · 分猎包、接穗剪、育苗匣 · fix-04

- 卡片：[内容第十八批 KIT-03](../../发布/2026-12-23-内容第十八批.md#kit-03)；设计 [阵营器具](../../../../plans/2026-12-15-faction-kits.md)里这三行
- 线程：fix-04（修复线四，接内容卡）· 会话随机标识 f04-kt03 · 认领 2026-12-23T23:44Z
- 基线：main `bef8cbab1` → 唯一分支 `collab/kit-03-r1` → PR 指向 main，由整合线程合并
- 写入范围：三件九档的道具数据、局内账与存读、替换前的预览和确认、普通兽战掉落的替换、苗圃减次的标记，文案中英、对应测试；共用文件只追加，不碰公共战斗文件
- 状态：已交付，等整合线程合并
- 做法：`core/inventory/trade_kits.gd`（认哪一种、档位、摆法）、`core/run/modules/trade_kit_module.gd`（步数、次数、候选、确认、存读）；战利品屏的换一份在 `ui/game/container_screen.gd`，苗圃少等在 `core/meta/nursery.gd`
- 给后来的效果：猎获换过后实例上记着 `kit_traded`，再要重抽同一份掉落（例如追迹者）先查 `TradeKits.touched`
- 测试：`tests/run/test_kit_03.gd`
