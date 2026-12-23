# QA-Departure-Funds · 携款快捷选项被遮挡

待排查 · [#1442](https://github.com/oZlUche/packsoudc/pull/1442) `876508d0fc36cf7584c8ce587079fbb1d0df75cb` · [复跑命令](../../../reports/testing/2026-12-15-earth-preview-bag-ui.md) · [对应开发截图](https://github.com/oZlUche/packsoudc/blob/7e2ac7df1/docs/reports/testing/evidence/2026-12-15-p06-2a-bags/p06_bags_en_large_7_two_boxes.jpg)

英文大号，1600×900，bag_access_shot.gd 第 7 幅双匣出发图。右下 Continue 和返回按钮覆盖 Coins to carry 下方 None、Half、All 的部分文字和按键。主线确认可见遮挡，未实测点击，尚不能归因于 2A。双匣预告仍可读。

请检验线对照原版与候选，覆盖有余额、空余额、无匣和双匣，检查中英三档显示、焦点和实际点击。期望携款选项与继续、返回各自完整可见，点击快捷金额不误出发。只影响此布局，交修复线处理，勿改动经济规则。
