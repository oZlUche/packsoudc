# MAP04-A · 沉根矿井：章节、地图、撤离 · fix-04

- 卡片：[内容第四批 MAP04-A](../../发布/2026-12-23-内容第四批.md#map04-a)；设计 [沉根矿井](../../../../plans/2026-12-23-map-04-sunken-mine.md)「入口、地图、撤离」
- 线程：fix-04（修复线四，接内容卡）· 会话随机标识 f04-m4a2 · 认领 2026-12-23T19:40Z
- 基线：main `af64ee6f9` → 唯一分支 `collab/map04-a-chapter-r1` → PR 指向 main，由整合线程合并；#3028（山径）未入 main 前先并它的分支往上做
- 写入范围：新增 data/authoring/chapters/sunken_mine.json、data/authoring/enemy_pools/sunken_mine.json（及导入产物）；thunder_ridge.json 只加 main_successor；塔形生成器的反向侵蚀与撤离位置设置；对应测试与证据
- 顺序：先推章节骨架和登记位置（敌池、事件表、产出），B/C/D/E 往这里追加；再补三档规模、侵蚀、撤离
- 状态：已交付（2026-12-23），PR [#3056](https://github.com/oZlUche/packsoudc/pull/3056) → main，等整合线程合并
- 实际做法：塔形 one_way 关、erosion_reversed 开；TowerMapConfig 加 extract_layout（mine = 入口下一层 + 中间层），付费点沿用「最深那处收费」的现有规则，正好落在中间层，没改其他图；旧档补开沿用 MAP03-A 的 GameFlow._backfill_main_successors；字体按并集补「井孢涌淹笼」

## 写死章节逐处判断（同 MAP03-A 清单，都没改）

| 位置 | 结论 |
|---|---|
| core_encounter._is_chapter、game_flow 核心见闻、core_rewards、ui/game/core_signs | 首领专属内容，归 MAP04-C 加两名首领时追加 |
| run_state 对非沙漏章节套用废墟核心 | 矿井不能套，保持只认废墟 |
| caravan_stop、disaster_eve 试行事件 | 不加 |
| jimie_path TRIALS | 留给设计线 |
| 沙漏 / 废墟专属节点与事件 | 不扩到矿井 |
| 校准与 tools 的 CHAPTERS 列表 | 只是统计 |
| 猎手 | 沿用难度规则（设计线 12-23 已定），矿井双向，不受单向问题影响 |
