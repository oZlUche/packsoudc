# MAP05-A · 冰封渡口：章节、两岸地图、撤离 · fix-04

- 卡片：[内容第七批 MAP05-A](../../发布/2026-12-23-内容第七批.md#map05-a)；设计 [冰封渡口](../../../../plans/2026-12-23-map-05-frozen-ford.md)「入口、地图、撤离」
- 线程：fix-04（修复线四，接内容卡）· 会话随机标识 f04-m5a8 · 认领 2026-12-23T18:45Z
- 基线：MAP04-A 分支（#3056 未入 main）并入 main `19bf34b8b` 之后 → 唯一分支 `collab/map05-a-r1` → PR 指向 main，由整合线程合并
- 写入范围：新增 data/authoring/chapters/frozen_ford.json、data/authoring/enemy_pools/frozen_ford.json（及导入产物）；sunken_mine.json 只加 main_successor；分层格阵新加「两岸」形状、三档规模、两岸各自的点位权重；对应测试与证据
- 顺序：先推章节骨架和登记位置（敌池、事件表、产出），B～F 往这里追加；先用塔形占位生成，再换成两岸形状
- 状态：已认领，未动代码
