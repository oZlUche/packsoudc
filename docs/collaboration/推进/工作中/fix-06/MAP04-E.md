# MAP04-E · 过磅房、塌巷道、菌廊 · fix-06

- 卡片：[内容第四批 · MAP04-E](../../发布/2026-12-23-内容第四批.md#map04-e)（协调者 2026-12-23T17:06Z 指派）；设计 docs/plans/2026-12-23-map-04-sunken-mine.md「三则事件」
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-23（已接手）
- 起点：main；唯一分支 `collab/map04-e-events-r1`，PR 指向 main，由整合线程合并
- 依赖：章节登记等 MAP04-A（fix-04），用到 MAP04-D（fix-05）的物品；先用测试直接加载事件数据
- 状态：已交付，等整合线程验收合并（PR 里带着 MAP04-A、MAP04-D 的提交，它们先进 main 后再并一次 main）
- 三则事件：过磅房、塌了一半的巷道、无声菌廊，登记在 sunken_mine.json 事件表，权重各 1、每图最多 1；字库补「咳塌巷廊磅街」
- 自测：tests/run/test_map04_events.gd 119 项；相关 6 套件 694 项 EXIT 0；证据 docs/reports/testing/map04-e/
