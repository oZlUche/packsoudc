# QA-Bag-Access · 新包候选与正数保底隔离

待修复及补验 · [#1442](https://github.com/oZlUche/packsoudc/pull/1442) `b6ab4af23974a094efab929a1393bcbab6a3521c` · [2A](../../推进/发布/P06-2A.md) · [主线报告](../../../reports/testing/2026-12-15-parcels-and-shield-hints.md)

- 仅限制 2A 的新包投放。主线实跑 [下限测试](https://github.com/oZlUche/packsoudc/blob/b6ab4af23/tests/run/test_p06_bag_access.gd#L99-L107) 通过，种子 11 下限 2 的 4000 抽中至少命中一只新包。测试要求与设计相反。[搜索分支](https://github.com/oZlUche/packsoudc/blob/b6ab4af23/core/run/search_session.gd#L331-L340) 给正数位也传入扩展候选和抽取档位。[难度样本](https://github.com/oZlUche/packsoudc/blob/b6ab4af23/data/authoring/difficulties/ascension_2.json#L35-L45) 有普通 [1,1,0]、高级 [2,1,1]。信使本体品质 1，在候选中按 2 抽。已有证据证明抽取函数允许新包，未断言实际高级点已出某一只。
- 修复线请在真实普通点核对洗牌前的来源。无下限或原始下限 0 的任意主抽位可出，两只都应能命中。原始下限为正的保底位即使降档也排除两只，其他候选比例、P04 行为与件数不变。保留正反例，分开验证两只包。旧局、资源、材料回落仍不出。勿改品质或售价。
- 排查线补验存读候选名单遇到外来 ID 或非法档位时是否扩大来源（RunState.read_p06_bags 只做键值形态检查，影响未证实）。走真实移动、遭遇、搜索、撤离再带入，核对空匣、双匣预告与失败结果，记录种子、节点和实际去向。新包投放以外的正常开发继续。

读档名单影响已确认，独立交 [QA-Bag-Save](QA-Bag-Save.md)。本单继续跟进正数保底与自然取得路线。

#1459 768da3bc7 普通点 5，种子 515，原始下限 [2,1,0] 抽 1600 次，3200 个正数位均未出新包，其他位牺牲匣 1、信使背囊 4。[实档与抽取证据](../../../reports/testing/2026-12-15-qa-parcel-upgrade.md)。仍待自然取得后撤离再带入、空匣与双匣等组合及与 #1467 合流验证。
