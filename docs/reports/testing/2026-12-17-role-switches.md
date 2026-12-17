# 角色开关与两项演练 · 12 月 17 日独立定向核验

[设计与交接](../../collaboration/推进/acceptance.md#role-switches) · [测试缺口](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#role-48) · [检验线独立报告](2026-12-17-qa-taste-manifest.md)

Linux，Godot 4.7.1.stable.official.a13da4feb。分别导出下表提交的项目、core、ui、data、assets、tests 和 tools，复用导入缓存，各自隔离 HOME 与用户数据，字号 medium。每版先跑 `godot --headless --import`，再用 `godot --headless --script res://tests/run_tests.gd -- <筛选词>`。导入与套件均退出 0，套件自报跳过和未覆盖均 0，仅限命中范围。

| 亲测提交 | 筛选词 | 断言与范围 |
|---|---|---|
| [#1804](https://github.com/oZlUche/packsoudc/pull/1804) 8c55ae941246f5cf90c5258286fff645252f451c | test_mod_04_pause | 125 通过。仅本局与共享设置、写失败回滚、暂停引用、混合两次存读、全关撤离 |
| [#1825](https://github.com/oZlUche/packsoudc/pull/1825) 1ba9257d4fe9b4ef04ad53a4536393b616ea6c46 | test_mod_07 | 67 通过。暂存只取回、原点遗留、摆放、增益、固有技能、餐食与烤制。生食对照单列 |
| [#1824](https://github.com/oZlUche/packsoudc/pull/1824) b0fa880213a788c2ece2005710a202fdd56927db | test_mod_15 | 54 通过。L1-15 实收、支付与离开，缺席项及计数替身四组合 |
| L1-14 77c255f0d9eeaf833e0f1560827997256c9f7ea9 | test_mod_15 | 13 通过。真实身家服务与禁用回退 |
| [#1822](https://github.com/oZlUche/packsoudc/pull/1822) da97de490788268d89924f8daa383baf16630bc3 | test_p07_trial_graft_offer | 核心 77、窗口 343 通过。第一笔保住两种和第二笔交换代价 |
| [#1820](https://github.com/oZlUche/packsoudc/pull/1820) 3b2f6a1f37c57a7efc2af56a9e1e98543a8c919d | test_p07_trial_drawtwo | A1 75、A2 46、窗口 440 通过。关窗待选读回、同种子、选第二条、重复提交及换章 |

## 还原与证据

- 04 对照 A1 仅清单、RunState、暂停测试及交件变化。07 复核新增配置、暂存、烤制和技能调用。04 的扩展 53 项与清理对照引用 [#1826](https://github.com/oZlUche/packsoudc/pull/1826)，不重复计入。
- 15 的第二版仅在隔离副本加入 b0fa88021 的 core/run/mod_15/，把[原探针](https://github.com/oZlUche/packsoudc/blob/b0fa880213a788c2ece2005710a202fdd56927db/docs/collaboration/推进/工作中/claude-3/MOD-15-evidence/test_mod_15_l114_probe.gd.txt) 作为 tests/run/test_mod_15_l114_probe.gd 导入。summary_reward 在禁用时仍走旧经济公式，pay、leave 保留已进入的交易。两版未联合接线。
- 39 用 n2 新采黑豆换山梨，原件去向与剩余种类共同判题。转到 n1 可从 12 盾换到 9 盾。仅验证旧候选交件版本，不含稍后合回 L2-11 的 [#1823](https://github.com/oZlUche/packsoudc/pull/1823)。30 对照上版新增待选、读回、界面与回放。旧请求、非法下标、未持牌、合法条数不足的拒绝为预期负例。首抽仍常显，展开式呈现未通过验收。

两项窗口另用 `xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/<入口>.gd -- --replay --lang=zh`。进程均退出 0，虚拟显示仅有 V-Sync 警告。两项回放均确认实例计数、全局随机流和 user:// 不变。

```text
p07_trial_graft_offer   REPLAY OK · 23 steps · 0 mismatches
p07_trial_drawtwo       REPLAY OK · 18 steps · 0 mismatches
```

## 局部保留

- 07 的 test_mod_07_run.gd:182 报「GridInventory.place: uid 3 已在本容器中，应先 remove」。未确认两侧样本成功落位，不能据此签生食等价。
- 04 退出 ObjectDB / resources 为 14525 / 3793，与检验线一致。15 两版分别为 51710 / 4374、14882 / 4368。零退出码仍带资源错误，只登记测试与工具问题，未据此判定实际玩法泄漏。
- 本轮无新增已证实的实局玩法缺陷。未重复完整回归，未覆盖正式角色合流、所有语言字号、未来版本回放、真人与实机。接线后按最终组合另验。
