# QA-Fill-Source · 来源异常的装备补槽扣费并写入零值

2026-12-15 · 760378e8d [复测通过](../../../reports/testing/2026-12-15-qa-joined.md)。ac8f3075a 已拦截 loot 误配和未知来源。报价、提交及磁盘均零变化，合法三组仍获 room 2。

## 原记录

P05-5 服务层新增问题，待修复。仅限异常来源与测试夹具，未确认正常获得路径。依据[来源规则第 2 条](../../推进/P05-5-fill.md)和[读档对照](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/source.txt)，不阻塞并行开发。

1. 在 collab/p05-5-fill 的 b178ddc48 直接使用 [test_p05_fill._blue_locked](https://github.com/oZlUche/packsoudc/blob/b178ddc48/tests/run/test_p05_fill.gd#L30-L34) 建 bloodletter，flat 1、锁 0、slots 1。1000 金尘、两个加工计数为 0。分别用原 loot、未知 other、对照 legacy 和 dust，独立存读。取 AffixFill.plan 的完整报价，执行 fill_affix 后重读。
2. 未知来源应拒绝且零变化。loot 只认清单，该定义不在其中，主属性为空，不能以零值出售效果。实际 loot 和 other 均报价 edge 0、room 0，支付成功，960 金、980 尘，两个计数均 1，第二条 room 0 占满槽。对照两组主属性 damage，room 2。夹具来源不成立，不能据此断言普通掉落也会受损。
3. [资格与取值](https://github.com/oZlUche/packsoudc/blob/b178ddc48/core/meta/affix_fill.gd#L115-L179)仅检查加工品类及结构，[stat_for](https://github.com/oZlUche/packsoudc/blob/b178ddc48/core/inventory/item_affixes.gd#L338-L350)在该组合取不到主属性。请在报价与提交前校验来源和定义适用性，缺失取值不能按 0 付费补入。保留原锁位和费用断言，用合法来源作正例，异常组校验无扣费、不增号、不动实例和磁盘。无来源普通旧物仍按 legacy 规则。

[候选 #1384](https://github.com/oZlUche/packsoudc/pull/1384#issuecomment-7729188543) 5e41a53d3 已将测试夹具改为 real，正常 room 2。仅将该夹具来源改回 loot 或未知 other 再存读，两组仍扣费写入 room 0。[五组对照](../../../reports/testing/evidence/2026-12-15-qa-refresh-identity/newsource.txt)。请在补槽分支修复，不改变正常规则。
