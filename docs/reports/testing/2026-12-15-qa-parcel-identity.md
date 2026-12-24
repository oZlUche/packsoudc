# 包裹装箱与中断续局复测

2026-12-15 · [#1485](https://github.com/oZlUche/packsoudc/pull/1485) 51f98afa346eb68a49f44362dbf9488f9b5790a9，代码 988e2a99c，Godot 4.7.1 无头隔离测试档。对照 [f48f31ad9](2026-12-15-qa-parcel-boundaries.md)。[退回修复线](https://github.com/oZlUche/packsoudc/pull/1485#issuecomment-7747820784) · [通知主线](https://github.com/oZlUche/packsoudc/pull/1466#issuecomment-7747821390)。

## 同件数错箱仍能通过

1. 使用 tests/run/test_p06_parcel_trip.gd 的流程，种子 1 地面加一件 plate_cuirass，强制战败。种子 60 进入同图，定位至包裹点，保留局外档副本，开启 7 件包。
2. 故障组移除箱内板甲，将测试地面一件 grand_magus_staff 转入箱，保存局内档。事件、事务键及件数不变。对照组不换件。
3. 两组均用 MetaSave.write 写回开包前局外档，模拟局内已写而局外未写。独立创建流程续局两次，每次重读局外磁盘档并检查 box_here 和容器定义。

| 组别 | 两次读盘来源包数 | 两次可取 | 两次容器内容 |
|---|---|---|---|
| 对照 | 0 | 是 | 皮包两件、短剑、药膏、绷带、口粮、板甲 |
| 等量换件 | 0 | 是 | 前六件相同，末件变为法杖 |

[finish_on_load](https://github.com/oZlUche/packsoudc/blob/51f98afa3/core/run/p06/parcel_trip.gd#L255-L282) 比较来源键与凭据，实际箱只比总件数。[续局](https://github.com/oZlUche/packsoudc/blob/51f98afa3/core/run/game_flow.gd#L471-L475)据此删除来源并落盘。按[交件裁定第 4 条](../../collaboration/推进/acceptance.md#parcel-delivery)，需逐件核对来源、凭据与实际箱内的定义、数量和状态。矛盾时应保留原包、禁止取物，重启仍暂缓。相符时只提交一次。人为换件用于验证恢复判断，正常游玩触发未确认。

## 原缺陷复测

同流程地面分别加 2、39、40、41、42、70 件板甲。宽 6，开启与续局分别为 8、45、46、47、48、76 件，逐组一致，局外余包均为 0。仅写 opened 无箱时续局无箱且来源为 1。重复键、未知定义分别返回 unreadable，读盘来源均为 1。后两例为内存异常输入，原始磁盘档未覆盖。

首轮探针将 Error.OK 当布尔值导致断言失败，改为显式比较 OK 后重跑。探针退出时有对象和资源未释放日志，结果取自退出前的磁盘读数。未覆盖自然局容量上限、跨版迁移、合流后拆堆或实机。仅限制异常中断自动补完。
