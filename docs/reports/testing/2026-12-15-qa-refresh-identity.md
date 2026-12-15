# 刷新身份与补槽实账 · 2026-12-15

main 99d25f455。[刷新 #1375](https://github.com/oZlUche/packsoudc/pull/1375) 代码 7bc29086e，简报 2b92f1257。[补槽 #1384](https://github.com/oZlUche/packsoudc/pull/1384) 代码 5e41a53d3，简报 ef1c60634，文档头 7f1f9ac2d。两线分别验证，补槽尚未合入新保护格式。沿用[第一次返修](2026-12-15-qa-refresh-retest.md)，不作合流放行结论。

Godot 4.7.1，导出提交，隔离 HOME。除图形验证外，专项用临时探针执行 `godot --headless -s <探针>`。以下完成的专项均退出 0，判定另比对读盘及业务结果。未改游戏、测试或配置。真人及实机后置。

## 刷新

- **7bc29086e 正常开发旧档回归（后续已修）**。[Legacy](../../collaboration/qa/未解决区/QA-Refresh-Legacy.md) 的[升级对照](evidence/2026-12-15-qa-refresh-identity/upgrade.txt)中 seed 是 4e677a130 实付未选，read 是新版重交原报价后换新，qr81、rr84 分别是同一已付档在旧版和新版直接换新。两边均有唯一整数保护 1 和完整报价。只有新版拒绝换新，未重扣。暂停该旧档换新路线。
- **7bc29086e 异常恢复退回（后续已修）**。[Pending](../../collaboration/qa/已复测/QA-Refresh-Pending.md) 的[正序](evidence/2026-12-15-qa-refresh-identity/target.txt)和[逆序](evidence/2026-12-15-qa-refresh-identity/reverse.txt)均通过原单改 UID、拒售和安全留旧。仅删除原保护仍可卖出原件。错挂保护再改 UID 后旧报价仍写 A，仍可把结果套给 B。未确认正常操作产生这些冲突。
- [Warn](../../collaboration/qa/已复测/QA-Refresh-Warn.md) 通过。Xvfb、OpenGL3、1600×1000，`xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s res://tests/run_tests.gd -- /test_p05_refresh_ui`。[真实帧](evidence/2026-12-15-qa-refresh-identity/frames.txt)与[统计](evidence/2026-12-15-qa-refresh-identity/frames.json)覆盖切语言、取消重选和鼠标付款。独立探针对中英三档选件等 6 帧，触发第三位，分别在[第 12 帧](evidence/2026-12-15-qa-refresh-identity/ui.txt)和[第 30 帧](evidence/2026-12-15-qa-refresh-identity/late.txt)先读裁剪区域，再做辅助定位对照。visible 三项依次为包含底部留白的外框、提示、付款键。外框底部不足一像素的裁切未影响内容。英文大号自动滚动 112，付款键底 881.5，视口底 893.2，取消未扣款。驱动不支持 VSync 的警告与业务无关。
- [Wait-Stats](../../collaboration/qa/未解决区/QA-Wait-Stats.md) 是工具统计偏差，定向总数 167、套件记 142。保留原始记录，不将差额认作跳过。

## 补槽

用[历史逐槽样本](https://github.com/oZlUche/packsoudc/blob/5e41a53d3/docs/reports/testing/evidence/2026-12-15-p05-4-refresh-samples/refresh_slots.tsv)中的定义集合交叉检查本版可补列表。对每件分别从新品质尘制和无词条旧物开始，各 1000 金尘，按容量连续补至满或空池。逐次重读，比对旧条前缀、新条正值和来源、出生槽 0、计数、件数、按档手算费用及原报价重放。两组各 126 件、291 笔，双向差集空，均有 21 件先达空池。[全定义记录](evidence/2026-12-15-qa-refresh-identity/catalog.txt)中 true 为尘制，false 为旧物。未据此推断抽取频率。

[候选实账](evidence/2026-12-15-qa-refresh-identity/cash.txt)使用全真料 bloodletter，锁首条。每组独立测试档，分别重复传同一 UID 卖出或炼化，重读再售再炼均为零。按价值 150 的五折、六成分别回收 75 金、90 尘。两种报价互换及待选期补槽均拒绝，状态不变。按满槽重交拒绝。[早期 b178ddc48 的盾牌实账](evidence/2026-12-15-qa-refresh-identity/shield.txt)回收 90 金或 108 尘。独立装备拆解入口沿用首轮不适用结论。

| 蓝装交易 | 费用（金/尘） | 卖出后 | 炼化后 | 总操作/补槽 |
|---|---|---|---|---|
| 不加工 | 0/0 | 1075/1000 | 1000/1090 | 0/0 |
| 只补槽 | 40/20 | 1035/980 | 960/1070 | 1/1 |
| 刷新留旧再补 | 60/30 | 1015/970 | 940/1060 | 2/1 |

- [来源异常](../../collaboration/qa/未解决区/QA-Fill-Source.md)在[初版](evidence/2026-12-15-qa-refresh-identity/source.txt)和[候选](evidence/2026-12-15-qa-refresh-identity/newsource.txt)均会付费写入 room 0。新版已改用合法 real 夹具，正例为 room 2。另有[旧报价提示](../../collaboration/qa/未解决区/QA-Fill-Stale.md)误报已补，实际未多付。
- [实走](evidence/2026-12-15-qa-refresh-identity/trip.txt)与[休眠对照](evidence/2026-12-15-qa-refresh-identity/dormant.txt)。kite_shield 初始 flat 1，刷新留旧锁 0 再补 room 2，余额 1250/1000 → 1190/970。test_p05_purple.KIT、种子 86，仓库出发、首点出生、试摆留两空格。临时移除新增条再复原，编译格挡原始值 100000 → 120000。用 ale 占一格降到 100000，移走回到 120000。注入大地守护，走到 21 撤离、结算、入库、读盘。UID 10 → 7 → 17，原条、锁 0、出生槽 1 和两条实际效果保留，临时层清除，仅一件。异位拒绝，原位因无候选拒绝。退出资源清理日志单列。
- 同一图形后端在[中英三档](evidence/2026-12-15-qa-refresh-identity/fui.txt)建屏 6 帧后选锁位蓝装，12 帧后费用、提示和按钮完整可见，取消余额和计数不变。[初版定向](evidence/2026-12-15-qa-refresh-identity/fill.json)执行 `godot --headless -s res://tests/run_tests.gd -- /test_p05_fill`，239 项通过。合流差集及剩余项留在[覆盖清单](../../collaboration/qa/未解决区/QA-Process-Coverage.md)。

## 后续提交 5e2d9d93c 覆盖的结论

独立运行 `godot --headless -s res://tests/run_tests.gd -- /test_p05_refresh`，[608 项](evidence/2026-12-15-qa-refresh-identity/repair.json)退出 0，含两件错挂、缺标记、安全留旧写失败回滚。[正序](evidence/2026-12-15-qa-refresh-identity/target-5e2d9d93c.txt)与[逆序](evidence/2026-12-15-qa-refresh-identity/reverse-5e2d9d93c.txt)实档重跑，售 A 返回 -1，未误写 B，正常换新写 A。Pending 通过。[有 key 的 4e677a130 旧档](evidence/2026-12-15-qa-refresh-identity/direct-5e2d9d93c.txt)直接换新成功。另用 a358653f7 自然支付未选即退出，[无 key 的早期档](evidence/2026-12-15-qa-refresh-identity/no-key.txt)仍只能留旧，是否允许唯一整数保护加快照作为独立证据，待主线裁决。该次仅定向，独立全量以表中 SHA 为准。

## 两个分支的独立全量

各自运行 `bash tools/test.sh --full`，均退出 0，内容 38 类一致，静态警告、脚本错误、非预期错误、失败、跳过和缺口均为 0。空池与地图失败负例、退出资源清理日志按原规则分类。基线为 4e677a130 的 63017 项、2157 个方法。基线方法均保留且计数无下降。独立异常档和服务层反例仍须另验。

| 代码 | 套件 | 总断言 | 按方法核对 |
|---|---:|---:|---|
| [7bc29086e](evidence/2026-12-15-qa-refresh-identity/lr84.txt) | 460 | 63185 | [差异](evidence/2026-12-15-qa-refresh-identity/lr84.tsv)新增身份 142 和帧方法，方法和 63160，异步差 25 已登记 |
| [5e41a53d3](evidence/2026-12-15-qa-refresh-identity/l85.txt) | 462 | 63352 | [差异](evidence/2026-12-15-qa-refresh-identity/l85.tsv)文案增 20，补槽逻辑 239、界面 76，方法和一致 |

## P05-6 首个服务提交

main cb30e7170 下发后，仅查 1fe3f8ff9 已提交服务。运行 `godot --headless -s res://tests/run_tests.gd -- /test_p05_transfer`，[96 项](evidence/2026-12-15-qa-refresh-identity/transfer.json)通过，退出 0。[跨档报价](../../collaboration/qa/未解决区/QA-Transfer-Session.md)独立反例两次复现。首次两个档均预览，第二次仅 A 取报价，B 未预览也能扣费。另做正常同档结算和重载重放。蓝盾交易一次扣 20 金、10 尘，来源不可再卖，目标和来源 UID 各重复传两次，实卖仅得 90 金或炼化仅得 108 尘。再读余额 1070/990 或 980/1098，仓库为空，重售失败。[实账](evidence/2026-12-15-qa-refresh-identity/tx.txt)。未验未提交界面，不以此认定整个阶段通过。
