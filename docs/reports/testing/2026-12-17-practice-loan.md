# 12 月 17 日 · MOD-18 万神院目录与 MOD-16 借包取件版本

两份隔离候选，分别核对差异并运行。Linux，Godot 4.7.1.stable.official.a13da4feb。每个提交独立导出 assets、core、data、project.godot、tools、tests、ui，复用导入缓存，分别隔离 HOME 和 XDG。以下在各项目根执行，两个版本导入均退出 0，无警告或错误。跳过及未覆盖计数只指本次筛选。

## MOD-18 · [#1843](https://github.com/oZlUche/packsoudc/pull/1843)

从 L1-23 402439129 对照到 [f8f1d554f2c08f5c4be3ccab943f7b57c86c678d](https://github.com/oZlUche/packsoudc/commit/f8f1d554f2c08f5c4be3ccab943f7b57c86c678d)。新增规则和宿主、测试、输出工具与本人记录，公共窗口未改。[测试源码](https://github.com/oZlUche/packsoudc/blob/f8f1d554f2c08f5c4be3ccab943f7b57c86c678d/tests/run/test_mod_18_practice.gd) · [交件调用表](https://github.com/oZlUche/packsoudc/blob/f8f1d554f2c08f5c4be3ccab943f7b57c86c678d/docs/collaboration/推进/工作中/claude-2/MOD-18-evidence/calls.md)

```sh
godot --headless --import
godot --headless --script res://tests/run_tests.gd -- test_mod_18
```

主线亲测，退出 0。真实目录行配可计数的窗口替身。核默认、四种组合、坏值、开发覆盖、原角色资格与改信。协防被关后返回军功牌，军功牌被关后返回协防，两项都关返回拾荒者，整个目录关闭回上级。连续两轮各回原行。旧按钮、重复进入、缺服务与无窗口为预期拒绝。账号、设置、随机流与实例号对照通过。

```text
最慢套件（仅计方法执行时间）
  1279.0 ms  50 项  res://tests/run/test_mod_18_practice.gd
跳过 0，未覆盖 0

======================================================
通过  50 项断言，1 个套件，耗时 1489 ms
======================================================
```

只确认目录与路由。实际弹窗的焦点、样本载入、键鼠、双语与窄窗未验。服务整体缺失已有拒绝用例，单一入口缺席时另一项实窗可用性留接线验证。

## MOD-16 · [#1837](https://github.com/oZlUche/packsoudc/pull/1837)

[前次结果](2026-12-17-loan-settle-map.md)之后，从 decb4979d 到 [3ab206576bd61a35e1ccd7896b9ccff7f0d5c210](https://github.com/oZlUche/packsoudc/commit/3ab206576bd61a35e1ccd7896b9ccff7f0d5c210) 只改工作记录和 [cfg 取值](https://github.com/oZlUche/packsoudc/blob/3ab206576bd61a35e1ccd7896b9ccff7f0d5c210/core/run/mod_16/mod16_loan_host.gd#L30)。先置空 Variant，存在设置再取 expedition_bags，继续交原 resolve 判定。未引入正式设置改写。

```sh
godot --headless --import
godot --headless --script res://tests/run_tests.gd -- test_mod_16
```

主线亲测，退出 0。借包规则与场景覆盖确认失效、写失败重试、开发关闭、出发后停用和读回归还、同款自有包。退出时仍有实例、资源、分配器和 RID 错误，保留原检验单。未确认泄漏来源，本轮无新增玩法失败。未复跑 Claude 快速层，未验证 MOD-27 正式准备页。

```text
最慢套件（仅计方法执行时间）
  6842.1 ms  35 项  res://tests/ui/test_mod_16_loan_flow.gd
  1697.4 ms  72 项  res://tests/run/test_mod_16_loan.gd
跳过 0，未覆盖 0

======================================================
通过  107 项断言，2 个套件，耗时 8945 ms
======================================================
WARNING: 11259 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2536)
ERROR: 5542 resources still in use at exit (run with --verbose for details).
   at: clear (core/io/resource.cpp:822)
ERROR: Pages in use exist at exit in PagedAllocator: N12VariantPools11BucketSmallE
   at: ~PagedAllocator (./core/templates/paged_allocator.h:170)
ERROR: 1 RID allocations of type 'N13RendererDummy15MaterialStorage11DummyShaderE' were leaked at exit.
ERROR: 154 RID allocations of type 'PN13RendererDummy14TextureStorage12DummyTextureE' were leaked at exit.
ERROR: 95 RID allocations of type 'PN18TextServerAdvanced22ShapedTextDataAdvancedE' were leaked at exit.
ERROR: 7 RID allocations of type 'PN18TextServerAdvanced12FontAdvancedE' were leaked at exit.
```

[规则答复与接续](../../collaboration/推进/acceptance.md#practice-loan) · [检验补差](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#practice-loan)。两版均未作阶段放行，真人体验与实机待统一验证。
