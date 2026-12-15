# QA-Refresh-Warn · 首次付款提示落在可视区外

待修复。Claude 实现，排查 Codex 复测。仅暂缓首次付费告知的界面放行。首次操作永久固定位置，玩家可能在未看到限制时扣款。未见实际损失证据。

[开发 #1375](https://github.com/oZlUche/packsoudc/pull/1375) · collab/p05-4-refresh · 基线 cdba50f43 · 被测 a358653f79b4e3f0ca99a2adcef314068a9f3c0e · [玩家操作](../../推进/P05-4-refresh.md#玩家操作)

1. 英文大字号，1600×1000，未锁的大魔导杖，1000 金、1000 尘。进铁匠铺刷新，选第三条 Edge，不滚动。
2. [同版报价图](https://github.com/oZlUche/packsoudc/blob/23bf44b5d/docs/reports/testing/evidence/2026-12-15-p05-4-refresh/p05_refresh_en_large_2_quote.jpg)与[主线独立图形运行](../../../reports/testing/2026-12-15-p05-refresh-core.md)一致。80 金、40 尘和 Pay and reroll 完整可见，首次永久锁位、保留原条也收费的说明完全在下方。可滚动，不是文案缺失。
3. [布局](https://github.com/oZlUche/packsoudc/blob/a358653f7/ui/game/refresh_box.gd#L170-L179)把提示放在付款键之后。[现有测试](https://github.com/oZlUche/packsoudc/blob/a358653f7/tests/ui/test_p05_refresh_ui.gd#L90)检查字宽和外框，不能证明实际可见。

付款生效前，费用、永久锁位、留旧收费必须与最终确认一起读到。可为首次操作设置明确确认区，不要求整个页面无滚动。不得提前扣费或抽取。中英三档字号核验实际裁剪区域，保留按钮宽度检查。反例为付款键可点击、提示在视口外。另测取消零扣、切语言、同位再刷与待选重进。真人与实机后置。

修复 PR、SHA、命令、退出码及复测结论待检验线回填。
