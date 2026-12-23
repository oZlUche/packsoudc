# MAP03-A · 雷鸣山径：章节、塔形地图、解锁与撤离 · fix-04

- 卡片：[内容首批 MAP03-A](../../发布/2026-12-23-内容首批.md#map03-a)（PR #3026 分支 claude/project-thread-camgbj）；设计 docs/plans/2026-12-23-map-03-thunder-ridge.md「入口与解锁」「地图」
- 线程：fix-04（修复线四，临时接内容卡）· 会话随机标识 f04-m3a7 · 认领 2026-12-23T16:40Z
- 基线：main `363259774` → 唯一分支 `collab/map03-a-chapter-r1` → PR 指向 main，由整合线程合并
- 写入范围：新增 data/authoring/chapters/thunder_ridge.json、data/authoring/enemy_pools/thunder_ridge.json（及导入产物）；clockwork_hourglass.json 只加 main_successor；core/map/generators/tower_*（规模、材料段）、core/map/map_source.gd；core/meta/meta_migrations.gd（旧档补开）；写死章节的十来处逐处判断；对应测试与证据
- 顺序：先推章节骨架和登记位置（敌池、事件表），B/C/D/E 往这里追加；再补三档规模、撤离提示、旧档补开
- 状态：已认领，未动代码
