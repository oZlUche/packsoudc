# EVENT-MORE-02 · 猎盟和使团的人在路上 · fix-04

- 卡片：[内容第二十一批 EVENT-MORE-02](../../发布/2026-12-23-内容第二十一批.md#event-more-02)；设计 [四则路上的事件](../../../../plans/2026-12-23-road-people-events.md)
- 线程：fix-04（修复线四，接内容卡）· 会话随机标识 f04-ev02 · 认领 2026-12-24T00:56Z
- 基线：main `187bad7e6` → 唯一分支 `collab/event-more-02-r1` → PR 指向 main，由整合线程合并
- 写入范围：四则事件数据、一种声望增减效果和它在事件编辑器里的选项、按阵营登场进池，文案中英、对应测试；共用文件只追加，不碰公共战斗文件
- 状态：已交 PR #3227，等整合线程合并
- 做法：效果 `change_reputation`（`Commissions.move_rep` 记局外账，`RunState.rep_moves` 记这一局动过）；`NodeRules.event_factions` 写哪些事件要等哪一方，开局按 `RunState.guests` 拿掉没到的
- 自测：`tools/test.sh --related test_event_more_02`；画面看过四则中英文和结果页
