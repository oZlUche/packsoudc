# MOD-03、05、06、09 独立定向核验

[原始输出与两张地图对照表](evidence/2026-12-17-mod-camp-map-progress/results.txt) · [后续接线](../../collaboration/推进/acceptance.md#camp-map-progress) · [报告索引](README.md)

Linux Godot 4.7.1 stable a13da4feb。按下列代码版本分别导出 core、ui、project.godot、data、assets、tools、tests，复用导入资源缓存，各版本隔离 HOME 并先跑 `godot --headless --import`。五份导入与下列命令退出码均为 0。套件命令为 `godot --headless --script res://tests/run_tests.gd -- <筛选>`。核对差异、断言与输出，只判定候选范围，不代替宿主接入或阶段回归。

## [MOD-03 A1](https://github.com/oZlUche/packsoudc/pull/1793) · [ef819688184e4271bda9028592126a49ec8f1ffe](https://github.com/oZlUche/packsoudc/commit/ef819688184e4271bda9028592126a49ec8f1ffe)

亲测 `test_layering test_mod03 test_p07_altar_preview`，4 套件 138 项通过。覆盖三神试用八种组合、旧键及缺定义、读回和已确认拜访、演练入口、神坛预览及分层。另跑 `godot --headless --script res://tools/mod03/faith_catalog.gd -- <输出.md>`，204 张含赐福 85、质变 56、强化 55、不进池 8。187 张仅知 kind 为 god。通过试用策略交接，保留逐牌触发时机及操作核对。未验实局预设连续三战、战中全自动或每张牌独立停用。

## [MOD-05](https://github.com/oZlUche/packsoudc/pull/1797) · [e7a3bf858e7ba84cf85685c0c6d9ff41e8eb2efb](https://github.com/oZlUche/packsoudc/commit/e7a3bf858e7ba84cf85685c0c6d9ff41e8eb2efb)

亲测 `test_mod_05` 两套 133 + 92 项通过。开发反馈到 A1，本头已含 A2 用例。跑 `godot --headless --script res://tools/mod_05_camp.gd -- --table`，核 11 项键、30 个动作与 8 组对照。关市场拒绝付费刷新、跳过免费补货，保留估价及补箭报价。关吃饭仍可改餐，关委托仍能领取。旧 meal 和 commission 目前会连带关闭营地对应入口。独立卖出、旧键解耦及设施单开按新裁决调整后再接，不将表格或替身计成真实付款成功。

## [MOD-06](https://github.com/oZlUche/packsoudc/pull/1790) · [3510e819587d416e9a837917aa48b235a8daef26](https://github.com/oZlUche/packsoudc/commit/3510e819587d416e9a837917aa48b235a8daef26)

亲测 `test_mod_06` 两套 594 项通过。另跑 `godot --headless --script res://tools/mod_06_map.gd -- --seed=11 --out=<输出.md>`，换 37 再跑。A10 马库斯，两图每种子各 18 行含默认，共 72 行。68 行正常，4 行预期拒绝均为 slice_ruins 的 search_off、all_off 命中必经搜索点 2。两种子 free_mode 单关预算 56→60，倒计时在。关倒计时 56→0，不再超时。猎手和侵蚀单关分开。接受地图策略交接。开发报告指出 A5 以上撤离点可能变化，A10 有难度直发精英箱路径，候选尚不能保证抽取前完全跳过，留给 07 实局对照。

## [MOD-09](https://github.com/oZlUche/packsoudc/pull/1800) · [105653463614ab2b2e5670afb33119359140eee8](https://github.com/oZlUche/packsoudc/commit/105653463614ab2b2e5670afb33119359140eee8)

亲测 `test_mod_09` 58 项。再从 [df2d6ca13](https://github.com/oZlUche/packsoudc/commit/df2d6ca138275d45968c9062003f9a6664679746) 单独导出，仅叠入上述代码的 `core/run/mod_09/`、`tests/run/test_mod_09_progress.gd` 及 UID，同组 58 项通过，不重复计数。接受接口移交。核重复撤离与胜利写入、关图鉴与成就分离、已有欠选、旧回放读出、行动预览与试算不写背包。胜利经验用信号，统计落盘用回调替身。未覆盖祷告、事件经验、正式 GameFlow 全链、跨会话重复提交和完整重播。

## 退出与限制

MOD-03 套件退出残留对象/资源 24319/5203，06 套件 42765/3809、两次制表 18044/3804 与 18284/3804，09 两版各 25664/3782。05 未见该日志。沿 [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1799) 补充证据。未判定为正式玩法缺陷。未运行全量、图形、真人和实机验证。T27 合回另引[检验线原报告](2026-12-17-qa-module-input.md)，本轮未重复复测。
