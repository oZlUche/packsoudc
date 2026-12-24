# RUBBING-01 · 旧地图册 · fix-04

- 卡片：[内容第二十批 RUBBING-01](../../发布/2026-12-23-内容第二十批.md#rubbing-01)；设计 [五处营地设施](../../../../plans/2026-12-23-camp-facilities.md)第三节
- 线程：fix-04（修复线四，接内容卡）· 会话随机标识 f04-rb01 · 认领 2026-12-24T00:28Z
- 基线：main `70c8882eb` → 唯一分支 `collab/rubbing-01-r1` → PR 指向 main，由整合线程合并
- 写入范围：撤离后拓一份、营地存档、出发页选用、按拓本复原形状与走过的点类型，文案中英、对应测试；共用文件只追加，不碰公共战斗文件
- 状态：已交付，等整合线程合并
- 做法：`core/run/map_rubbing.gd`（拓、存、按拓本铺图、重新分配没走过的点）；入口在营地委托页的「旧地图册」和出发页的「用拓本」；存在 `commissions.perks` 的 `rubbings`、`rub_offer`
- 测试：`tests/run/test_rubbing_01.gd`
