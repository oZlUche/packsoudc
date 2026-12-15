# QA-Catalog-Reason · 仅含空白的排除原因仍通过校验

**2026-12-15 · 已复测通过。** [#1354](https://github.com/oZlUche/packsoudc/pull/1354) 修复 `2161e2b96`，于 `d8e1695f8` 独立复查。正式原因接受，空值、空白、错误类型及缺键均有配方定位。[报告与证据](../../../reports/testing/2026-12-15-qa-purple-retest.md)。

## 原始记录

**工具缺陷，待 Claude 修复，排查线复测。** 不阻塞紫档正式名单或金档准备。正式配置为钟摆刃写了专属工艺原因，未发现正式配方漏放或误放。限制「每个排除项有原因」这一检查的证明范围。

[开发 PR #1354](https://github.com/oZlUche/packsoudc/pull/1354) · 蓝档父版 `8570552b8` 尚无此校验，`2aa382521` 引入，复现于 collab/p05-3-purple `2ddaf548d`。依据[合批验证方式](../../推进/验证方式.md)及 [CraftCatalog](https://github.com/oZlUche/packsoudc/blob/2ddaf548d/core/meta/craft_catalog.gd#L96-L110)。[负例原始结果](../../../reports/testing/evidence/2026-12-14-qa-purple-batch/negative.txt)。

## 复现

1. 复制 StandardCraft.rules()，每组独立，仅改 excluded 中 smith_pendulum_blade 的值。对照原值、空串、三个空格、删除该键。无需改磁盘作者表。
2. 以 CraftCatalog.audit 审核 35 张配方。把该组规则用 set_rules_for_test 置入隔离进程，向 ContentImporter.Context 注册 data/items 全部 426 件，调用 validate_economy(ctx, report, {})。对照 test_p05_catalog.run_library 和 run_old_coverage。最后恢复规则。
3. 预期空串、空白与缺少原因都报告具体配方。实际删除键会报 craft_rules 错误，两个空值均 0 错。输出原因只剩「配置排除：」或其后空格，两项测试仍通过。另设未知门槛时导入能拒绝，排除探针没读到覆盖配置的可能。

## 修复与验收

[配置检查](https://github.com/oZlUche/packsoudc/blob/2ddaf548d/core/meta/craft_catalog.gd#L52-L63)只查 ID 与名单冲突，exclusion_of 加前缀后才查空。请在原开发线验证原始原因是去掉首尾空白后非空的字符串。无效值显式列配方和字段，不能靠前缀通过。保留现有负例，补空串、纯空白及合法原因对照，确认正式名单、自动排除类别和导入行为不变。请回填 PR、SHA、命令及退出码。
