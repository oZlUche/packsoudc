# QA-Bag-Save · 异常存档扩大普通搜索来源

**修复候选通过。** [#1467 aab7a0c2c](https://github.com/oZlUche/packsoudc/pull/1467#issuecomment-7744408163) · [实档与抽取证据](../../../reports/testing/2026-12-15-qa-parcel-upgrade.md)。下为原始交接。

**待修复，仅异常存档。** [#1442 交接](https://github.com/oZlUche/packsoudc/pull/1442#issuecomment-7742694853) · [定向报告](../../../reports/testing/2026-12-15-qa-forge-bags.md)。与 [正数保底](QA-Bag-Access.md) 分开处理。

1. b6ab4af23974a094efab929a1393bcbab6a3521c。按 test_p06_bag_access._flow_run(c,true,true) 开种子 1 构筑样本局。分别在 to_dict 的 p06_bags 加入 chana=2、travelers_old_pack=2，JSON 往返后 RunState.from_dict。普通点 5 调 _open_search，分别指定会话随机种子 404 和 322，执行第一次 search。
2. 期望仅信使背囊、牺牲匣可由该字段新增。实际 found 分别出现刹那、旅人的旧背包。单改 messenger_pack=4 时也进入 extra_tier，未量化概率。未见正常局自然生成异常名单，未证明重复入库。
3. [read_p06_bags](https://github.com/oZlUche/packsoudc/blob/b6ab4af23/core/run/run_state.gd#L1636-L1648) 只过滤键值形态。[candidates](https://github.com/oZlUche/packsoudc/blob/b6ab4af23/core/run/search_session.gd) 将库中有定义的额外项追加回普通池。请按存档版本校验来源与允许档位，不让异常项扩池。保留合法开局快照在来源关闭后续读、旧局缺键、P04 与资源点对照。补候选和实际抽取断言，不删原有负例。
