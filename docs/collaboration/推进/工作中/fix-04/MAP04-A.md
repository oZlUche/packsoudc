# MAP04-A · 沉根矿井：章节、地图、撤离 · fix-04

- 卡片：[内容第四批 MAP04-A](../../发布/2026-12-23-内容第四批.md#map04-a)；设计 [沉根矿井](../../../../plans/2026-12-23-map-04-sunken-mine.md)「入口、地图、撤离」
- 线程：fix-04（修复线四，接内容卡）· 会话随机标识 f04-m4a2 · 认领 2026-12-23T19:40Z
- 基线：main `af64ee6f9` → 唯一分支 `collab/map04-a-chapter-r1` → PR 指向 main，由整合线程合并；#3028（山径）未入 main 前先并它的分支往上做
- 写入范围：新增 data/authoring/chapters/sunken_mine.json、data/authoring/enemy_pools/sunken_mine.json（及导入产物）；thunder_ridge.json 只加 main_successor；塔形生成器的反向侵蚀与撤离位置设置；对应测试与证据
- 顺序：先推章节骨架和登记位置（敌池、事件表、产出），B/C/D/E 往这里追加；再补三档规模、侵蚀、撤离
- 状态：已认领，未动代码
