# RIDGE-HUNTER-01 · 单向山路上的猎手 · fix-04

- 卡片：[内容第三批 RIDGE-HUNTER-01](../../发布/2026-12-23-内容第三批.md#ridge-hunter-01)；设计 [雷鸣山径「猎手沿用难度规则」](../../../../plans/2026-12-23-map-03-thunder-ridge.md#ridge-hunters)
- 线程：fix-04（修复线四，接内容卡）· 会话随机标识 f04-rh1k · 认领 2026-12-23T19:40Z
- 基线：main `af64ee6f9` → 唯一分支 `collab/ridge-hunter-01-r1` → PR 指向 main，由整合线程合并；#3028（山径）未入 main 前先并它的分支往上做
- 写入范围：core/run/hunters 下猎手的出生点、移动、战败后退按「到不到得了」处理（看道路是否单向，不写章节名）；对应测试与证据。双向地图逐种子结果不变
- 状态：已交付（2026-12-23），PR [#3057](https://github.com/oZlUche/packsoudc/pull/3057) → main，等整合线程合并
- 实际做法：HunterSystem.one_way = 图上有单向路（不看章节名）。只在 one_way 时：出生点改为顺着路走得到玩家、不是首领和撤离点、尽量远、同样远取低一层（_reachable_spawn）；移动不进首领、撤离点和再也追不上玩家的点；「驱逐并驻守」只在不堵死玩家上山路时驻守（may_guard），否则照常走动。猎手只往上走由单向路本身保证；玩家被赶回沿来路，原本就能退回下一层
