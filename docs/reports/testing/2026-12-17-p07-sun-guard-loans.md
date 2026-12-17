# P07 · 日神挑战、借包离场与协防计算

2026-12-17 · 主 Codex · [设计裁定](../../collaboration/推进/acceptance.md#sun-guard-loans) · [退出码、对照表与重放节选](evidence/2026-12-17-p07-sun-guard-loans/results.txt)

在隔离检出分别运行三个代码提交。Godot 4.7.1.stable.official.a13da4feb，Linux，每版独立 HOME。每次 `godot --headless --import`，再 `godot --headless -s res://tests/run_tests.gd -- /test_p07_<模块>`。表用 `godot --headless -s res://tools/p07/p07_<模块>.gd -- <参数>`。重放以 `--replay --lang=en` 替换表参数，中文用 `--replay --lang=zh` 并去掉无头参数，Xvfb 1920×1200，OpenGL3、llvmpipe、Dummy 音频、大号字。以下 13 次调用均退出 0。

| 交件与模块 | 表参数 | 独立实测 | 范围 |
|---|---|---|---|
| [#1694](https://github.com/oZlUche/packsoudc/pull/1694) [cc0804dc2](https://github.com/oZlUche/packsoudc/commit/cc0804dc2a67ed98ffaf377471e33c54001ea36d) `trial_sun` | `--table` | 807 项，中英各 17 步，差异 0 | 从 3335a5572 核新增判定与窗口，3af308162 只补交件 |
| [#1682](https://github.com/oZlUche/packsoudc/pull/1682) [34ab69a2f](https://github.com/oZlUche/packsoudc/commit/34ab69a2f0982cfe2814087774eb5b2f1989e971) `loan_layout` | `--a2` | 1303 项，中英各 65 步，差异 0 | 相对[前次](2026-12-16-p07-loan-ten.md)补保护、同款自购和离场。实测在 #1697 合回前 |
| [#1703](https://github.com/oZlUche/packsoudc/pull/1703) [6bcd27178](https://github.com/oZlUche/packsoudc/commit/6bcd271787677f5cea07e12c142bee2acb17334c) `marcus_guard` | `--table` | 43 项，表无差异 | 从 9c4e7170c 核独立计算和工具，a9bd30aec 只补交件 |

## 复核的玩法

- 日神选 B。原本日击 46、夜击 80，转移后 40、86，净差 0。换 A 时 B 在第 7 秒先命中仍留给 A。夜间高防样本长战 B 在第二夜 18.9 秒由 31.5 到 36.9，整场净差 −5.4，仍达标。A 全挡未达标，单件耗尽未接到。未专造取回时双方走法都倒下的情况。
- 借包五条模拟行程的去向差集均空。自购 9001 换 B 后归架。战败口粮 9006 按模拟保护回仓。借件保护、非空丢包和重复结算按预期拒绝。图鉴、仓库、待领、遗失包与真实旧档没有跨系统实接，模拟结果仅用于核身份与防重。
- 马库斯四面 5 点盾，手算 5 + 15 × 40% = 11，对照无协防取 5。9、5、5 三盾中主盾失效再恢复为 13 → 7 → 13。两面 1.0001 副盾实际合计贡献 0.8001。独立 7 与盾组 7 并列取天生 0 号。未验证任意混合层顺序、真实受击、四盾棋盘交互或反伤回调。

中文图形重放仅见虚拟显示不支持切换垂直同步的告警。以上范围未发现新的玩法失败，未做全量、全部字号与分辨率、真人或实机验证。阶段尚未放行。[检验线修复结论](2026-12-17-qa-ten-write.md)按各自被测版本单独引用。
