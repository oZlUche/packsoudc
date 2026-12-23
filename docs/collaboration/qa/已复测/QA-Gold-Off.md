# QA-Gold-Off · 金档关档用例漏迁旧空名单

**2026-12-15 · 复测通过，已关闭。** [#1367](https://github.com/oZlUche/packsoudc/pull/1367) 的 `ca8a0cb08`、`32535cff4` 在 `cdba50f43` 复测。原关档检查保留，旧配置新增 11 项，定向 266 项通过。解除本单限制，整档交主会话裁定。[报告与报价重交证据](../../../reports/testing/2026-12-15-qa-gold-off.md)。

## 原始记录

**新增测试覆盖缺口，待 Claude 修复。** 只限制金档旧负例完整迁移的结论。实际拒绝、零扣与资格恢复均正常，无玩家损失证据。其他路线并行，阶段放行由主会话决定。

[交接 #1367](https://github.com/oZlUche/packsoudc/pull/1367#issuecomment-7722764122) · [执行单第 3 条](../../推进/P05-3-gold.md) · [独立对照](../../../reports/testing/evidence/2026-12-15-qa-gold-live/off.txt)

1. 父版 [ae7416a2b](https://github.com/oZlUche/packsoudc/blob/ae7416a2b/tests/run/test_p05_gold_prep.gd#L20-L30) 在 run_config 检查金档关闭、名单空，科技、铺级与带出齐备时大魔导杖仍返回 craft.not_listed。
2. 复核 [2e144f48b](https://github.com/oZlUche/packsoudc/blob/2e144f48b/tests/run/test_p05_gold.gd#L13-L18) 的 _off 与 run_off。只改 on，名单仍列大魔导杖，实际检查 craft.tier_off。[判定顺序](https://github.com/oZlUche/packsoudc/blob/2e144f48b/core/meta/standard_craft.gd#L76-L80)先查名单，再查开关。蓝档法师杖有未列入对照，未覆盖此处金档旧配置。
3. 在金档版本给同一测试档备齐实物，分别读父版 craft_rules.json 和 _off()。前者返回不在清单，后者返回档未开，各三种模式均拒绝，账本不变。恢复正式规则，资格仍在。开发简报将两种情形列为已对应，实际仅后一种有金档自动断言。

请保留现有带名单关档和恢复检查，追加旧规则副本对照。关闭、名单空，去掉该配方的 real_only，断言旧状态及 craft.not_listed，三种提交零变化，恢复后可制作。开放正例仍冷读正式文件。请回填修复 PR、SHA、命令和退出码，排查线复测两种拒绝与重开。

[全量和方法差异](../../../reports/testing/2026-12-15-qa-gold-live.md)另确认旧 run_differences 的 real_keys 为空未随旧配置迁移。请在同一对照显式核对旧值为空、恢复后为 slot:1。
