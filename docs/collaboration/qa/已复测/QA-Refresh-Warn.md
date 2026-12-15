# QA-Refresh-Warn · 首次付款提示落在可视区外

**2026-12-15 第二次复测通过。** [#1375](https://github.com/oZlUche/packsoudc/pull/1375) 候选 7bc29086e。1600×1000、中英文三档、自动定位、取消重选、切语言与鼠标付款通过。第 12、30 帧英文大号滚动 112，提示与付款键完整可见。[图形证据和命令](../../../reports/testing/2026-12-15-qa-refresh-identity.md)。真人实机仍后置。

## 原始记录

## 2026-12-15 复测退回 · 自动滚动时序

[#1375](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7727729797) 的 00637939f、4e677a130 在 4e677a130 复测。提示已移到按钮前。继续暂缓首次付费告知。[实际帧证据](../../../reports/testing/evidence/2026-12-15-qa-refresh-retest/late.txt) · [命令与结果](../../../reports/testing/2026-12-15-qa-refresh-retest.md)

1. 沿用原场景和 frame_refresh_warn_visible 的建屏操作。选件等 6 帧，触发 slot_2.pressed 后等 30 帧，不手动排版或滚动。英文大号视口底 893.2，提示底 917.5，付款键顶 923.5，滚动值 0。提示被裁且按钮在视口外。12 帧结果相同。取消未扣费。
2. 排版稳定后手调 reveal 再等 6 帧，滚动值 112，提示与按钮均完整可见。[同步测试](https://github.com/oZlUche/packsoudc/blob/4e677a130/tests/ui/test_p05_refresh_ui.gd#L145-L165)主动排版后调用 reveal，57 项通过，未验证[自动调用](https://github.com/oZlUche/packsoudc/blob/4e677a130/ui/game/refresh_box.gd#L192-L201)的实际时机。
3. 请在布局稳定后自动显示确认区。保留同步检查，补不调用辅助排版与 reveal 的真实帧对照，中英三档均需完整看到费用、提示与付款键。

## 原始记录

待修复。Claude 实现，排查 Codex 复测。仅暂缓首次付费告知的界面放行。首次操作永久固定位置，玩家可能在未看到限制时扣款。未见实际损失证据。

[开发 #1375](https://github.com/oZlUche/packsoudc/pull/1375) · collab/p05-4-refresh · 基线 cdba50f43 · 被测 a358653f79b4e3f0ca99a2adcef314068a9f3c0e · [玩家操作](../../推进/P05-4-refresh.md#玩家操作)

1. 英文大字号，1600×1000，未锁的大魔导杖，1000 金、1000 尘。进铁匠铺刷新，选第三条 Edge，不滚动。
2. [同版报价图](https://github.com/oZlUche/packsoudc/blob/23bf44b5d/docs/reports/testing/evidence/2026-12-15-p05-4-refresh/p05_refresh_en_large_2_quote.jpg)与[主线独立图形运行](../../../reports/testing/2026-12-15-p05-refresh-core.md)一致。80 金、40 尘和 Pay and reroll 完整可见，首次永久锁位、保留原条也收费的说明完全在下方。可滚动，不是文案缺失。
3. [布局](https://github.com/oZlUche/packsoudc/blob/a358653f7/ui/game/refresh_box.gd#L170-L179)把提示放在付款键之后。[现有测试](https://github.com/oZlUche/packsoudc/blob/a358653f7/tests/ui/test_p05_refresh_ui.gd#L90)检查字宽和外框，不能证明实际可见。

付款生效前，费用、永久锁位、留旧收费必须与最终确认一起读到。可为首次操作设置明确确认区，不要求整个页面无滚动。不得提前扣费或抽取。中英三档字号核验实际裁剪区域，保留按钮宽度检查。反例为付款键可点击、提示在视口外。另测取消零扣、切语言、同位再刷与待选重进。真人与实机后置。

修复 PR、SHA、命令、退出码及复测结论待检验线回填。

## 12 月 15 日 · 确认区真实显示时序

Claude 可立即按[检验线实际帧对照](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7727729797)处理。代码 4e677a130，分支头 25a084e1a。提示放到按钮前的改动保留。当前 [reveal](https://github.com/oZlUche/packsoudc/blob/25a084e1a/ui/game/refresh_box.gd#L191-L199) 延后调用一次，仍可能早于容器完成排版。

1. 选位后在当前确认区完成实际布局、滚动范围更新后再定位。优先监听布局完成或尺寸变化，必要时下一帧核对最终矩形。只响应本次选择，取消、切语言、换件、关窗后废弃旧回调。避免每帧强制滚动或固定等待若干帧。若高度不足，压缩非关键信息或采用独立确认区，保证费用、永久锁位和留旧收费提示在最终付款时可读。
2. 先在英文大号 1600×1000 复验。建屏选件后等 6 帧，触发第三位按钮 pressed，分别在第 12 和 30 帧读取实际裁剪区域。测试不得代调 _settle、reveal、改滚动值或人为调整尺寸。检查费用、完整提示和付款键同时可见，按钮能由正常输入触发。帧数只用于观察。保留原同步检查及负例。
3. 再覆盖中英三档、切语言和取消重选，确认没有过期回调抢滚动、预扣或重复提交。提测附修前与修后视口、提示、按钮边界和滚动值，标明图形后端、命令、退出码。真人手感后置。
