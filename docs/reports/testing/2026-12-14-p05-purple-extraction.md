# P05-3 B5 · 紫档带出认证核心验证

主 Codex 独立定向，基线 `8570552b8`，被测 [4db94d94d](https://github.com/oZlUche/packsoudc/commit/4db94d94d2a12a7cd7cbbda7251498a4ab23ba18)，[#1354](https://github.com/oZlUche/packsoudc/pull/1354) 至 `a09233a46` 仅追加文档证据。检查了发现记录、结算、局外吸收、配方开关和用例差异。隔离副本导入前逐文件核对 12,701 个 Git 对象，无额外 gd 脚本。Godot 4.7.1.stable.official.a13da4feb。

## 复现

独立 HOME 和 TMPDIR，godot 指向上述版本，图形使用 Mesa 软件渲染。

```sh
godot --headless --editor --import --path .
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_purple /test_p05_blue /test_p05_craft
LIBGL_ALWAYS_SOFTWARE=1 xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy --path . --script res://tests/run_tests.gd -- /test_p05_purple_ui
```

## 实测边界

- 铁匠铺 3 级，未带出时提交拒绝且局外状态不变。种子 271 标准套装、构筑小样，直接开启普通搜索点并关闭遇敌搜索三次，程序放入背包，再走到可支付的撤离点执行 GameFlow.extract。重载保留资格，测试重新设置铺级和资金、尘，不能据此证明这些字段的存档兼容。三种做法提交后仓库三件、带回背包一件，种子 1407 携尘制品再出发。
- 对照组直接设置终局。正常原件及寄存后取回可认，战败、托付、未取回、成交回购、同定义换件、定义或来源不符均拒绝。估算、旧档缺字段和重复结算不发资格。成交回调用例不覆盖真实撤单。
- 中英文默认字号铁匠铺锁定说明与按钮、报价和尘制提交。界面用例直接注入带出记录，实际资格由上一条探索路线验证。未验证三档字号布局、自然遇敌与掉率。真人和实机留待统一验证。
- [QA-Purple-Coverage](../../collaboration/qa/未解决区/QA-Purple-Coverage.md) 随合批核查。魔导杖与秘银附魔长剑尚未纳入此代码。全库差集、卖炼实账及阶段完整回归由检验线负责。开发者自测未计入独立结果。

## 结果

[无头原始日志](evidence/2026-12-14-purple-core/headless.txt) 6 套件 693 项通过，含紫档逻辑 94 和界面 14。[图形复跑](evidence/2026-12-14-purple-core/graphics.txt) 1 套件 14 项通过，重复项不累加。导入、无头、图形退出码均为 0。两轮所选套件均跳过 0。未见脚本错误或新增玩法失败。重复结算警告来自负例。无头退出仍有既有类别的清理日志（10,317 个对象、5,045 份资源未释放），未定位归因。图形驱动不支持垂直同步设置。

同件带出代表路线通过，紫档整批待验。按[执行单](../../collaboration/推进/P05-3-purple.md)继续并行开发，金档保持关闭。
