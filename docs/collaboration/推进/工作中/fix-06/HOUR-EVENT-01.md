# HOUR-EVENT-01 · 四则沙漏事件 · fix-06

- 卡片：[内容第三批 · HOUR-EVENT-01](../../发布/2026-12-23-内容第三批.md#hour-event-01)（协调者 2026-12-23T16:42Z 指派）；设计 docs/plans/2026-12-23-hourglass-content.md 第二节
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-23T17:05Z（已接手）
- 起点：main `de2924319`；唯一分支 `collab/hour-event-01-r1`，PR 指向 main，由整合线程合并
- 范围：四份事件数据（中英文）、登记 clockwork_hourglass.json 的 chapter_events、每图上限写进 node_rules/standard.json；只用现有后果
- 状态：已交付，等整合线程验收合并
- 与卡片不同的两处：撬钱箱打的是沙漏敌人池里抽出的敌人（start_battle 不能指定敌人），没有「打赢 +40 金」（现有后果里没有只在打赢时给的）；字库缺「袖怀赊储炭」，改写文案绕开，「储物格」改称「写着名字的小柜」，没动字体
- 自测：tests/run/test_hour_events.gd 449 项；相关 6 套件 1388 项 EXIT 0；静态警告 0；证据 docs/reports/testing/hour-event-01/
