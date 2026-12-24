# 追索途中切换试验与末次换件

main 49dcb478a，测试 [#1418](https://github.com/oZlUche/packsoudc/pull/1418) 06ca6380d16c00bba140061d377e48c1dcefc6d0，Godot 4.7.1 headless。正式次数模块接入重建分支后首次核对这一组合。未合入 #1428 的处置修复，沿用上轮独立证据。

## 方法与结论

两份隔离测试档，走 [Switch](../../collaboration/qa/未解决区/QA-Recovery-Switch.md) 的同一出发路线。仓库预置装备，begin 带入，run.fail 触发战败，resume 与 finish_result 结算。首次放置后 save_and_quit，分别开启或关闭试验，save_settings、GameSettings.load_from 后 continue_run。后续三次每趟重建流程、开启试验、读回设置。结算后重新从磁盘读取局外记录并调用 P06Rebuild.report。没有修改追索字段。

- 全程开启，首趟未取正常回 waiting。再两趟后刹那到期，当次胸甲被选中。旧键进登记簿一份，下一趟仍一份，资格保留。胸甲不在重建名单，not_allowed 符合预期。
- 关闭后续局，旧局已结算但仍是 active_run，三次重开都没有落点，新损失无法登记。属于试验设置与结算冲突，未判定首个引入版本。
- 仅开发设置路径，未实测导出包、真人操作、实际重建交易或关闭期间已取回的分支。退出有 ObjectDB 与资源释放提示，无脚本错误。未观察到工具改变账目。

## 日志节选

settled 依次为组别、追索结果、旧局是否结算、记录状态。retry 为组别、从零计的趟次、放置结果、节点、剩余次数及是否仍绑定旧局。persisted 为是否原键、定义、资格原因及归档数。

```text
QA seed on chana waiting
QA placed on placed 2
QA setting true
QA settled on left true waiting
QA retry on 0 placed 2 1 stale=false
QA result pending waiting chana
QA persisted [true, "chana", "recoverable", 0]
QA retry on 1 placed 2 0 stale=false
QA result selected waiting plate_cuirass
QA persisted [true, "chana", "eligible", 1]
QA persisted [false, "plate_cuirass", "not_allowed", 1]
QA retry on 2 placed 2 2 stale=false
QA result pending waiting plate_cuirass
QA persisted [true, "chana", "eligible", 1]
QA persisted [false, "plate_cuirass", "not_allowed", 1]
QA seed off chana waiting
QA placed off placed 2
QA setting false
QA settled off  true active
QA retry off 0 closed -1 2 stale=true
QA result pending active chana
QA persisted [true, "chana", "recoverable", 0]
QA retry off 1 closed -1 2 stale=true
QA result pending active chana
QA persisted [true, "chana", "recoverable", 0]
QA retry off 2 closed -1 2 stale=true
QA result pending active chana
QA persisted [true, "chana", "recoverable", 0]
```
