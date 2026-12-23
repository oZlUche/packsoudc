# RUINS-EVENT-01 · 三则废墟事件 · fix-06

- 卡片：[内容第五批 · RUINS-EVENT-01](../../发布/2026-12-23-内容第五批.md#ruins-event-01)（协调者 2026-12-23T17:57Z 指派）；设计 docs/plans/2026-12-23-ruins-events.md
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-23（已接手）
- 起点：main `ede6fbc5e`；唯一分支 `collab/ruins-event-01-r1`，PR 指向 main，由整合线程合并
- 范围：三份事件数据（中英文）、登记 free_mode.json 的 chapter_events、每图上限写进 node_rules/standard.json；只用现有后果
- 状态：已交付，等整合线程验收合并（分支并了 #3047、#3059，它们进 main 后再并一次 main）
- 缺字改写：「井」「凳」「搪」「掰」「蹭」不在字库，标题改为「深洞边的桶」「两张马扎」，碗改「瓷碗」，「掰开」改「扳开」；没动字体
- 拿吃的换：交出身上最不值钱的一件食物（MAP03-E 的标签筛选），选项写出是哪件
- 自测：tests/run/test_ruins_events.gd 306 项；相关 5 套件 921 项 EXIT 0；警告 0；证据 docs/reports/testing/ruins-event-01/
