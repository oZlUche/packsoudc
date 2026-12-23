# LIVE-SIGHT-01 · 敌人财富、战后进账、战前四秒转正 · fix-06

- 卡片：[内容第五批 · LIVE-SIGHT-01](../../发布/2026-12-23-内容第五批.md#live-sight-01)（协调者 2026-12-23T17:57Z 指派）
- 线程：fix-06（修复线六）· 会话 011mv65c · 认领 2026-12-23（已接手）
- 起点：#3058 整合分支 `collab/integ-p07-l1`（尚未进 main）；唯一分支 `collab/live-sight-01-r1`，PR 指向 main，#3058 进 main 后再并一次
- 范围：L1-14、L1-15、L1-22 从 `earth_trial` 拆出、对所有角色默认可用；先查清 QA-Enemy-Wealth-Refresh
- 状态：已交付，等整合线程验收合并（#3058 进 main 后再并一次 main）
- 改动：map_screen.wealth_on() 不再看 earth_trial（教程图除外）；P07BattleReceipt.start 移出试用开关块，非教程局都建账；P07FourSecond.shown 不再要求十牌与安德烈乌斯（十牌那几项仍只在十牌开着时算）；P07EnemyWealth.board_of 改用预览编号
- QA-Enemy-Wealth-Refresh：复现不了，判为取帧工具时序，见 docs/reports/testing/live-sight-01/README.md
- 自测：相关 21 套件 1842 项 EXIT 0；警告 0
