| 场景 | 跳过前各段 | 欠金币 | 欠件 | 去向 仓库 / 券 / 不收 | 同原预览 | 跳过结果 | 实领金币 | 待入库 | 跳过后各段 |
|---|---|---|---|---|---|---|---|---|---|
| 新档 | start=open prologue=open prologue_2=open | 250 | 11 | 9 / 0 / 2 | true | ok | 250 | 0 | start=claimed prologue=claimed prologue_2=claimed |
| 第一段已领 | start=legacy prologue=claimed prologue_2=open | 150 | 2 | 2 / 0 / 0 | true | ok | 150 | 0 | start=legacy prologue=claimed prologue_2=claimed |
| 第二段进行中 | start=legacy prologue=claimed prologue_2=in_progress | 150 | 2 | 2 / 0 / 0 | true | ok | 150 | 0 | start=legacy prologue=claimed prologue_2=claimed |
| 旧档迁移 | start=legacy prologue=legacy prologue_2=open | 150 | 2 | 2 / 0 / 0 | true | ok | 150 | 0 | start=legacy prologue=legacy prologue_2=claimed |
| 仓库满 | start=open prologue=open prologue_2=open | 250 | 11 | 9 / 0 / 2 | true | ok | 250 | 4 | start=claimed prologue=claimed prologue_2=claimed |
| 存盘失败 | start=open prologue=open prologue_2=open | 250 | 11 | 9 / 0 / 2 | true | save_failed | 0 | 0 | start=open prologue=open prologue_2=open |
| 缺件 | start=open prologue=open prologue_2=open mod161_bad=open | 250 | 11 | 9 / 0 / 2 | true | missing_item | 0 | 0 | start=open prologue=open prologue_2=open mod161_bad=open |
