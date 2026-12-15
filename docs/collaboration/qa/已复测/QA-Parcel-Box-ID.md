# QA-Parcel-Box-ID · 中断后错号容器仍删源

**修复候选复测通过，归档。** #1503 65d63a944 含 #1466 的 1caf41a4a。[独立复测](../../../reports/testing/2026-12-15-qa-held-recheck.md)。原开发头仍待接入修复，阶段放行由主线决定。

## 历史记录

严重，#1466 合流 1caf41a4a，限定中断补完与重访。仅同版故障注入确认。[交接](https://github.com/oZlUche/packsoudc/pull/1485#issuecomment-7749415778) · [证据](../../../reports/testing/2026-12-15-qa-held-view.md)

种子 1 遗失板甲，60 同图开包。只把 parcel_trip.box 改为 different-container，保存局内档，写回开包前局外档。连续两次续局原包为 0，held=false，VIEW 返回 restore。预期编号冲突时保留原包并禁止访问。

[补完](https://github.com/oZlUche/packsoudc/blob/1cb79155c/core/run/p06/parcel_trip.gd#L308-L334)未核对容器号，[凭据和容器](https://github.com/oZlUche/packsoudc/blob/1cb79155c/core/run/p06/parcel_trip.gd#L370-L399)取号来自同一字段。建议先按真实本局、地图、事件独立计算预期编号，再决定能否删源和重访。验收包括错误号重启仍暂缓，正确号只提交一次，合法取空不补发。自然触发未确认。
