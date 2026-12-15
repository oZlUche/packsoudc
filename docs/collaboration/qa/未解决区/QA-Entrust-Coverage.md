# QA-Entrust-Coverage · 来源断言与共用托付覆盖

P06-1 [#1394 简报](https://github.com/oZlUche/packsoudc/blob/cdf7e8a84/docs/collaboration/推进/2026-12-15-claude-1-P06-1-entrust.md) · [验证方式](../../推进/验证方式.md)。这是工具与覆盖交接，正常开发继续。

1. Claude 自测 `78a9468ad` 全量 60028 项有 1 项失败，退出 1。[cdf7e8a84](https://github.com/oZlUche/packsoudc/commit/cdf7e8a84) 将 `tests/inventory/test_fusion_reform_c.gd` 的 `run_no_random_source` 总数从 30 改为 31，报告仅复跑该项。固定总数会误报正常新增，也识别不了等量错换。请修复线对照独立的来源约定、配方和特殊物品清单与实际 ID 集合，报告双向差集。保留全定义遍历、生成池排除、图鉴可见、非法引用扫描，不能仅删总数或用同一标签生成两侧预期。覆盖等量错换、漏标和错误入池负例。试验版与正式来源按[设计答复](../../推进/acceptance.md#p06-followup)分别核对。
2. 请排查 Codex 对照扩容档、旧锁定档接远程、跨章余次、仓满待领重启只领取一次。既有用例能覆盖的引用实际版本和结果即可。跨档旧确认及试验包变现沿用 [Session](../已复测/QA-Entrust-Session.md) 与 [Gift](../已复测/QA-Entrust-Gift.md)，不重开。
3. 并入最终候选时记录 Godot 4.7.1 全量实际 SHA、命中、退出码和剩余缺口。单项重跑不能替代全量结论。

## 2026-12-15 · 检验线补验

[78a9468ad 实档记录](../../../reports/testing/2026-12-15-qa-overflow.md)已覆盖 3×3、4×4 旧整箱锁定转远程、双重读及仓满战败跨进程收取。成功撤离双满丢失转 [Overflow](../已复测/QA-Entrust-Overflow.md)。同一远征跨章仍未确认，来源集合和最终候选全量继续待补。

[2cd706e4e 复测](../../../reports/testing/2026-12-15-qa-entrust-fix.md)已核对来源差集、负例、旧档和容量回退。跨章、最终合流全量仍待补。

**P06-2、3 增量**　合流时核对 `5b83712af` 增包后的独有与随机来源集合，保留已验差集方法。另核对 [e123155b5 的 run_rules](https://github.com/oZlUche/packsoudc/blob/e123155b5/tests/run/test_p06_lost_pack.gd#L40-L50) 直接断言生产配置为 3 的问题。按独立配置核对实读次数，保留固定三次样本，增加改配置后实际记录和窗口一致的对照。补永久词条、附魔、拆堆及跨进程重启，区分地面与棋盘样本。只补缺口，最终候选再核全量。
