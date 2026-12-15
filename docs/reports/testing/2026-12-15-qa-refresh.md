# 单槽刷新独立复核 · 2026-12-15

[开发 #1375](https://github.com/oZlUche/packsoudc/pull/1375) 的代码 a358653f7，简报 23bf44b5d。Godot 4.7.1 stable a13da4feb，隔离用户目录、临时本地档。按[设计](../../collaboration/推进/P05-4-refresh.md)复核新增机制。父版本 cdba50f43 尚无刷新。未修改游戏、测试脚本或正式配置。

**暂缓异常待选恢复与换新路线。** [QA-Refresh-Pending](../../collaboration/qa/未解决区/QA-Refresh-Pending.md) 在已付档只改槽号，重读换新后写错位置，互斥条共存。未确认常规操作会产生异常档。[QA-Refresh-Quote](../../collaboration/qa/未解决区/QA-Refresh-Quote.md) 在同号同件同位换完整报价或只交前缀时误报成功，未再收费。两项均已[交接](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7725162261)。[逐组证据](evidence/2026-12-15-qa-refresh/pending.txt)中空串表示成功，结果数组依次为金、尘、累计号、待选已清、仍受保护。

## 正常档与资金核算

用 tests/run/test_p05_refresh.gd 的金杖夹具建两个独立档，各放两件相同装备，分 UID。各 1000 金、1000 尘。对第一件第三条付费两次，先留旧再换新。每笔读档后尝试解除保护、单卖、重复 UID 批卖与炼化，再重交原报价。受保护件无法变现，重交与原快照一致。首笔混选两件并重复第二件，只卖出第二件一次。选择后再交旧号与旧报价均拒绝，锁仍为索引 2，前两条不变，第三条换成 room 2。

按基础价值 600、卖价五折、炼化损耗四成独立计算。两次合计扣 160 金、80 尘，另一件入账 300 金。再对目标重复提交同一 UID，读档后再卖和炼化均无收益。[实录](evidence/2026-12-15-qa-refresh/normal.txt)与下表一致。未复现复制、丢失、重扣或重复回收。

| 目标处理 | 最终金 | 最终尘 | 操作号 | 剩余件数 |
|---|---:|---:|---:|---:|
| 卖出一次 | 1440 | 920 | 2 | 0 |
| 炼化一次 | 1140 | 1280 | 2 | 0 |

## 增量对照

- 将[既有逐槽样本](https://github.com/oZlUche/packsoudc/blob/924413a0e/docs/reports/testing/evidence/2026-12-15-p05-4-refresh-samples/refresh_slots.tsv)的每组词条倒序，以长度减一再减原索引定位同一条。对照候选、三位小数概率、空池拒绝和四档金尘费 10/5、20/10、40/20、80/40。[126 个定义、1789 个位置](evidence/2026-12-15-qa-refresh/reverse.txt)中空池 246、单选 532、多选 1011，差异 0。该对照不测随机频率。
- Xvfb、OpenGL3、1600×900，独立执行 test_p05_refresh_ui 的 flow 和 fit。中英文核对取消、付费、重开基地恢复、留旧与换新，三档字号查适配。[84 项](evidence/2026-12-15-qa-refresh/ui.txt)无失败、跳过或缺口。其余补充探针均为 headless，四组退出码均为 0。未覆盖独立装备拆解、真人体验和实机。
