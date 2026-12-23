# 配置清单、工坊适配与鉴定双选 · 主线定向核验

2026-12-17 · Godot 4.7.1.stable.official.a13da4feb · [裁决](../../collaboration/推进/acceptance.md#manifest-workshop)

各版分别从对应 SHA 导出项目文件，隔离用户目录，复用导入缓存后分别执行 `godot --headless --import`，均退出 0。下表套件以 `godot --headless --script res://tests/run_tests.gd -- <过滤词>` 运行，计数限定于所列范围。

<a id="manifest"></a>
## MOD-04 A1 · 清单与面板

[#1804](https://github.com/oZlUche/packsoudc/pull/1804) · [b6a97f94b95fa13cc1e538dcfc250a8d73bdcf77](https://github.com/oZlUche/packsoudc/commit/b6a97f94b95fa13cc1e538dcfc250a8d73bdcf77) · [解析实现](https://github.com/oZlUche/packsoudc/blob/b6a97f94b95fa13cc1e538dcfc250a8d73bdcf77/core/run/modules/module_manifest.gd) · [面板用例](https://github.com/oZlUche/packsoudc/blob/b6a97f94b95fa13cc1e538dcfc250a8d73bdcf77/tests/ui/test_mod_04_panel.gd)

核对 3dd3afec6、7f16eb121 与当前头，设置页、计时模块、run_module、ui_theme、modal_focus 和 bake.gd 与 main f8ab8c097 内容一致。面板另有清单与坏值切换。实际配置和本局状态分列，缺服务与依赖循环是注入样本，现有 16 项无新增硬依赖。

| 亲测 | 结果 | 退出 |
|---|---|---|
| test_mod_04 | 清单 29、开发面板 6，均通过。含依赖缺失与成环、坏值、开局运行态及切换 | 0，有退出残留 |
| 默认清单 | 首次命令漏了参数分隔符，实际按默认开局，种子 1，countdown 从 no_run 到开。仅作默认观察 | 0，有退出残留 |
| 带分隔符重跑混合清单 | 种子 1，belt 为 bad，hunters 为 off，开局两者均 disabled。newkey 保留 true，标明 unknown，未安装 | 0，有退出残留 |
| Xvfb 另跑 test_mod_04_panel | 6 项复核通过，含复制 16 行、坏值提示及切换清除坏值。仅见虚拟显示 V-Sync 警告 | 0 |

```sh
godot --headless --script res://tools/mod_04_manifest.gd -- '{"belt":"off","hunters":false,"newkey":true}'
xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 --script res://tests/run_tests.gd -- test_mod_04_panel
```

无头退出日志摘录按套件、默认、混合排列。断言和进程退出码不能证明资源已释放。

```text
13038 ObjectDB instances were leaked at exit / 4828 resources still in use at exit
10089 ObjectDB instances were leaked at exit / 4828 resources still in use at exit
10087 ObjectDB instances were leaked at exit / 4827 resources still in use at exit
```

A1 的清单与开关显示通过。[退出清理交原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#manifest-exit)。未核系统剪贴板外部粘贴、全语言布局、A2 暂停恢复及续玩。

## MOD-11 · 工坊宿主交件

[#1815](https://github.com/oZlUche/packsoudc/pull/1815) · [d787cf548f6473078c9930ec6f61fd0bc00e521c](https://github.com/oZlUche/packsoudc/commit/d787cf548f6473078c9930ec6f61fd0bc00e521c) · [宿主](https://github.com/oZlUche/packsoudc/blob/d787cf548f6473078c9930ec6f61fd0bc00e521c/core/meta/mod_11/mod11_workshop_host.gd) · [上次 50eed031b 对照](2026-12-17-soup-soil-workshop.md)

[增量](https://github.com/oZlUche/packsoudc/compare/50eed031b17d0ddd1094bccc67bfdfc50f10edab...d787cf548f6473078c9930ec6f61fd0bc00e521c) 涉及规则文件、宿主 UID、A2 测试与交件文档。独立重跑结果如下。

| 亲测 | 结果 | 退出 |
|---|---|---|
| test_mod_11 | 规则 56、宿主 55 通过。关首次锁位拒无锁件，原位可刷新，换位拒绝。已付款重发与结清、补槽和转移拒绝、分档制作与普通锻造分开对照 | 0 |
| test_p05_rollback | 原规则 30 与界面 9 通过 | 0 |
| test_layering | 12 项通过，开发方先前报告的分层失败在本次定向运行未出现 | 0 |
| `godot --headless --script res://tools/mod_11_workshop.gd -- --table` | 已列出报价、提交、结清、制作、开发覆盖与面板入口 | 0 |

拒绝与失效报价是预期负例。适配层通过。原服务首次锁位报价与提交、开发设置读取及面板提示仍需 MOD-13 接入并在组合候选验证。Claude 的全量及告警记录见 [工作记录](https://github.com/oZlUche/packsoudc/blob/d787cf548f6473078c9930ec6f61fd0bc00e521c/docs/collaboration/推进/工作中/claude-2/MOD-11.md)，本次未复跑完整回归或告警收集器。两版均未做真人体验、实机验证或阶段放行。

<a id="drawtwo"></a>
## T30 A1 · 揭晓两条后保留原条

[#1820](https://github.com/oZlUche/packsoudc/pull/1820) · [4cd9c3c7a21478749a898af4c4fd3359ad02754a](https://github.com/oZlUche/packsoudc/commit/4cd9c3c7a21478749a898af4c4fd3359ad02754a) · [题目判定](https://github.com/oZlUche/packsoudc/blob/4cd9c3c7a21478749a898af4c4fd3359ad02754a/core/run/faith/p07_trial_drawtwo.gd) · [三项答复](../../collaboration/推进/acceptance.md#drawtwo-a1)

相对 L2-12 0b4a99540 仅新增本题核心、测试、工具、UID 与记录。亲跑 `test_p07_trial_drawtwo`，1 套 75 项全过，退出 0。另跑 `godot --headless --script res://tools/p07/p07_trial_drawtwo.gd -- --table`，退出 0。

- 预览只读。A 第 1 槽有 3 条，pct 首抽 61.5%，入选 90.8%，另外两项各入选 54.6%。B 第 1 槽有 flat、room，B 第 2 槽只有 flat，返回 s2_few。未持牌拒绝和缺少第二条均属预期负例。
- 同一起点揭晓 edge、pct。保留 flat 加工数 0，达成。采用第一或第二条分别变为 edge、pct，加工数均为 1，均未达成。工具报告随机流、物品编号和 user:// 不变。
- A1 核心通过。使用演练样本与真实鉴定模块。A2 关窗读回、键鼠、窄窗和双语仍待交，未验正式物品或实机。
