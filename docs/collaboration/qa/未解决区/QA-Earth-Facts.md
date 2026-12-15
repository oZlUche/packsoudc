# QA-Earth-Facts · 双盾战后提示与时间轴

修复线已核，版式已定，待修复 · [#1476](https://github.com/oZlUche/packsoudc/pull/1476) · [主线实测](../../../reports/testing/2026-12-15-earth-events.md) · [对应开发截图](https://github.com/oZlUche/packsoudc/blob/545b5f944/docs/reports/testing/evidence/2026-12-15-p07-1d-earth-events/p07_1d_en_large_battle_end.jpg)

[修复线实测](https://github.com/oZlUche/packsoudc/pull/1476#issuecomment-7748197561) 在 `3bb50fcd0` 英文 1777×1000 下，大、中字号分别遮挡时间轴和播放键下沿 15、9 px，已影响点击。[裁定](../../推进/acceptance.md#earth-footer) 采用 A，左右分别以底栏可用区域为限，溢出按 B 在对应侧滚动，命中区域也须限界。右侧为空时不占用输入，不改中央按钮位置。核对两种分辨率、中英三档、传递与无传递、长行换行和原详情点击。保留战记 3～4 行。

- 在 `9fd9331b8` 按报告的英文 large 命令重放，1600×900 战后左下方反馈框上边与时间轴左端及回放图标下沿相交。两面同名盾的坐标和数值可读，未验证对点击的影响。`545b5f944` 未改反馈框，未重拍。
- 请排查线核对大号下时间轴、回放、继续和原有反馈的显示与点击。保留来源、目标、各自增量及原反馈，不删信息、不缩小玩家字体。修复线程按实际影响处理，复测中英文三档及原本无传递的结果页。仅影响战后显示。
