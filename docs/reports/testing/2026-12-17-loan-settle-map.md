# 12 月 17 日 · 借包、结算、地图与换装

[主线判断](../../collaboration/推进/acceptance.md#loan-settle-map) · [待补验证与退出清理](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#loan-settle-map)

## 主线亲测

Linux，Godot 4.7.1.stable.official.a13da4feb，无头、medium。按表中提交各建独立副本，导出 core、ui、project.godot、data、assets、tools、tests，复用导入缓存，隔离 HOME 与 XDG_DATA_HOME。依次执行 `godot --headless --import` 和 `godot --headless --script res://tests/run_tests.gd -- <过滤词>`。四次导入无错误或警告。八套件共 1082 项通过，自报跳过及未覆盖均为 0，仅限筛选范围。

| 候选、被测头 | 过滤词 | 断言 | 导入 / 测试退出码 | 退出残留实例 / 资源 |
|---|---|---:|---|---|
| [MOD-07 #1825](https://github.com/oZlUche/packsoudc/pull/1825) [486daccb7](https://github.com/oZlUche/packsoudc/commit/486daccb74264926758bf21404d990c19a02b658) | test_mod_07_map test_mod_07_camp | 47 + 46 | 0 / 0 | 36585 / 3891 |
| [MOD-10 #1838](https://github.com/oZlUche/packsoudc/pull/1838) [7fa1b48f4](https://github.com/oZlUche/packsoudc/commit/7fa1b48f4afd399122b063f77fe784b33112dc8d) | test_mod_10 | 60 + 54 | 0 / 0 | 42963 / 3812 |
| [MOD-16 #1837](https://github.com/oZlUche/packsoudc/pull/1837) [decb4979d](https://github.com/oZlUche/packsoudc/commit/decb4979ded6c1488ebca4568c7e1439e46bde19) | test_mod_16 | 72 + 35 | 0 / 0 | 11266 / 5541 |
| [T32 #1830](https://github.com/oZlUche/packsoudc/pull/1830) [b2b926281](https://github.com/oZlUche/packsoudc/commit/b2b9262810f7e2b2de661b68b7f594b70ead96b7) | test_p07_trial_checkedgear | 58 + 710 | 0 / 0 | 未见异常 |

- **07**　地图与营地分开跑，包含组合拒绝不扣款、两次读回、A10 精英箱、营地入口、出发吃饭。查阅 GameFlow 的菜单接口及设施开关。未覆盖完整路线库存与行动数差异、所有直接编辑入口，不重复认定旧生食用例。
- **10**　核结算表与实际 GameFlow 的战败、撤离、重复结算和战后记录。可选项全关由 settle_switch 注入，仍结必需账，保留原去重。MetaState.absorb 提示已结算不再发属预期。此头包含 A2 代码，但本次仅跑结算和接线两套，不含物品编译与全部进度开关矩阵。
- **16**　核准备页三名适格角色、资格覆盖、试摆与同款自有、变更后旧确认拒绝、写档失败退回和成功后防重、停用后撤离与重登。对照[调用表](https://github.com/oZlUche/packsoudc/blob/decb4979ded6c1488ebca4568c7e1439e46bde19/docs/collaboration/推进/工作中/claude-2/MOD-16-evidence/calls.md)，出发走真实场景，配置临时替换仍是替身。未证明正式设置入口、跨档或所有归还路线已接入。
- **T32**　另跑 `godot --headless --script res://tools/p07/p07_trial_checkedgear.gd -- --replay`。默认中文 19 步，0 不符，退出 0。含占位拒绝、卸换、预查、开打对照、关窗读回、换章、上限与空间布局。回放末确认编号、全局随机流和 user:// 文件未改变。英文 19 步与 60 张截图为开发简报所述，未计入本次独立回放。

前三组均有 ObjectDB 警告、资源在用错误，16 另报 PagedAllocator、Shader 1、Texture 153、ShapedTextData 95、Font 7。仅证实测试进程退出异常，未据此判为游戏内泄漏。由检验线沿原单跟进。未验阶段全量、正式合流、独立有渲染截图、真人或实机。下一步按任务表继续 10 的 A2 和 27 的正式候选接入。
