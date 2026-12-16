# QA-Process-Session · 刷新和补槽可拿另一档的报价直接付款

**2026-12-15 已定向复测通过** · [#1375](https://github.com/oZlUche/packsoudc/pull/1375) 5b17cac53 合入 [#1384](https://github.com/oZlUche/packsoudc/pull/1384) 568a1817c 后[独立复测](../../../reports/testing/2026-12-15-qa-batch4.md)。限此修复组合，a60b4a2d9 尚未集成。下为原始记录。

高优先，待 Claude 修复线程处理。已[请主线暂缓跨档旧报价确认](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7732342378)。正常同档、已付待选和 P06 并行。服务层确认，界面自然跨档未确认。与[转移已修项](../已复测/QA-Transfer-Session.md)不同入口。[刷新规则](../../推进/P05-4-refresh.md) · [补槽规则](../../推进/P05-5-fill.md)。

## 复现和实账

1. 用 test_p05_fill._blue_locked 建两件真料 bloodletter。两个独立本地 SaveSlots，依次 use_slot、各自 MetaState.allocate_uid 得到 1 和 2，仓库顺序相同。均只有 flat 1、锁位 0、金尘各 1000、零操作，无待选。分别 save_meta。
2. 同一 GameFlow 先 load_slot(1)，仅在档 1 为 UID 1 取 AffixFill.plan 的 key。load_slot(2)，直接 fill_affix(1,key)。另起一组改取 AffixRefresh.plan 下标 0，按同一顺序 refresh_affix(1,0,key)。各自再读两个文件。另跑 1→2→1 和不切档对照。
3. 预期跨档旧报价失效，两个档均无扣费、无新条、无待选、无计数变化。实测两种提交均返回空错误。档 1 不动，档 2 补槽后 960/980，room 2，加工和补槽各一次。刷新组 980/990，加工一次，产生待选。切回原档也接受旧报价。每组扣一次，未见重扣。
4. [5e41a53d3](../../../reports/testing/evidence/2026-12-15-qa-batch4/historyfill85.txt)、[226f5cc41](../../../reports/testing/evidence/2026-12-15-qa-batch4/historyfix89.txt) 和 [collab/p05-6-transfer a60b4a2d9](../../../reports/testing/evidence/2026-12-15-qa-batch4/historygame.txt) 均复现，属于转移合流前已有缺口。日志 disk 为档号、金、尘、加工数、补槽数、待选是否空、件数、目标词条。

## 修复方向

请分别核对 [AffixRefresh 的报价和提交](https://github.com/oZlUche/packsoudc/blob/a60b4a2d9/core/meta/affix_refresh.gd#L268-L329)与 [AffixFill](https://github.com/oZlUche/packsoudc/blob/a60b4a2d9/core/meta/affix_fill.gd#L187-L265)。建议将未付款确认绑定当前读档会话，切档后即使再切回也不能沿用。已付款的凭据须能按原规则恢复，尤其不能使存读后的合法待选只能留旧。两条入口分别验证直接切换、切回、同档新报价一次成交、重交无重复扣费及有无完整凭据的旧档。读同一档后是否统一要求重新报价请主线明确。[运行方式](../../../reports/testing/2026-12-15-qa-batch4.md)，修复 PR、SHA 及复测待填。
