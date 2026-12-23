# MAP03-A · 雷鸣山径：章节、塔形地图、解锁与撤离 · fix-04

- 卡片：[内容首批 MAP03-A](../../发布/2026-12-23-内容首批.md#map03-a)（PR #3026 分支 claude/project-thread-camgbj）；设计 docs/plans/2026-12-23-map-03-thunder-ridge.md「入口与解锁」「地图」
- 线程：fix-04（修复线四，临时接内容卡）· 会话随机标识 f04-m3a7 · 认领 2026-12-23T16:40Z
- 基线：main `363259774` → 唯一分支 `collab/map03-a-chapter-r1` → PR 指向 main，由整合线程合并
- 写入范围：新增 data/authoring/chapters/thunder_ridge.json、data/authoring/enemy_pools/thunder_ridge.json（及导入产物）；clockwork_hourglass.json 只加 main_successor；core/map/generators/tower_*（规模、材料段）、core/map/map_source.gd；core/meta/meta_migrations.gd（旧档补开）；写死章节的十来处逐处判断；对应测试与证据
- 顺序：先推章节骨架和登记位置（敌池、事件表），B/C/D/E 往这里追加；再补三档规模、撤离提示、旧档补开
- 状态：已交付（2026-12-23），PR [#3028](https://github.com/oZlUche/packsoudc/pull/3028) → main，等整合线程合并
- 写入范围的实际变化：没有动 map_source.gd 和 meta_migrations.gd。规模放在 TowerMapConfig 里（新文件 tower_scale.gd）；旧档补开改成每次读档时按已打赢的核心补发后继解锁（GameFlow._backfill_main_successors），不升存档版本；另加 core/run/one_way_exits.gd、地图屏提示与确认框、UiText 六条文案

## 写死章节逐处判断（都没改）

| 位置 | 做什么 | 结论 |
|---|---|---|
| core_encounter._is_chapter、game_flow 核心见闻、core_rewards、ui/game/core_signs | 各图首领的图鉴、奖励、路标 | 首领专属内容，归 MAP03-C 加山顶首领时追加 |
| run_state 对非沙漏章节套用 RuinsCore | 废墟核心规则 | 山径不能套，保持只认废墟 |
| caravan_stop（Q39 试行）、disaster_eve（Q41 两图试行） | 试行事件只在指定图出 | 山径不加，保持单一侵蚀压力 |
| jimie_path TRIALS | 寂灭之路各图考验 | 冰、毒留给后续章节，属设计问题，交设计线 |
| hourglass_station、clock_vent_station、hourglass_core、magus_lamp、guardian_rack、ruins_core、inverted_library、supply_race、core_intel_preview | 各图专属节点与事件 | 地图专属，不扩到山径 |
| 校准与 tools 里的 CHAPTERS 列表 | 分析脚本 | 只影响统计，不影响游戏 |
| 猎手 | 由难度机制生成，没有按章节排除的开关 | 设计写「不放猎手」，要不要加开关交设计线 |

