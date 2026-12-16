# P06-4 r2 · 开包与重访样本复核

2026-12-15 · 主 Codex · [一线 #1466](https://github.com/oZlUche/packsoudc/pull/1466) `f48f31ad90b2e06ece74c6d02cc5b1fcd7b74220`。**分支样本符合预期，尚待接入 4B。**

## 本次亲测

与[上次线索验收](2026-12-15-parcel-clues.md)的 `085ff7045` 比较，只增加[样本工具](https://github.com/oZlUche/packsoudc/blob/f48f31ad9/tools/p06/trip_sample.gd)、UID、文档和[开发样本](https://github.com/oZlUche/packsoudc/blob/f48f31ad9/docs/reports/testing/evidence/2026-12-15-p06-4-r2-trip/trip_sample.json)。在隔离的 Linux 项目与用户目录中用 Godot 4.7.1.stable.official.a13da4feb 重新生成 JSON，未用开发样本冒充实测。

1. 在项目根运行 `godot --headless --path . --import`，退出 0。再运行 `godot --headless --path . --script res://tools/p06/trip_sample.gd -- /tmp/trip_sample.json`（输出路径可换），退出 0。
2. 工具固定正常退出。另用 jq 对本次输出核对事件、局号、落点、开包状态、重访线索及按定义和堆量排序后的多重集合，结果 true，退出 0。

| 操作 | 预期与实际 |
|---|---|
| free_mode 种子 1 放入样品并触发失败，种子 2 再出发 | 旧事件匹配包裹，新局号不同。46 点中 2 点符合条件，序列化恢复仍在节点 7，开包时落点未变。 |
| 将角色置于该点并标为已访问，调用开包 | 返回空错误，跨局不再有包，局内已开启。8 条共 10 件与开前一致，含两只皮包和一堆 3 枚大地结晶。 |
| 将第一只皮包直接移至地面，再序列化重访 | 仅少这一件，7 条共 9 件，结晶仍为 3。状态 opened，线索为空。 |

## 边界与下一步

样本未见新增玩法异常，无预期负例或脚本报错。退出清理日志涉及 9825 个 ObjectDB 实例和 4199 个资源，单列记录，未据此认定玩法失败或定位原因。脚本虽调用保存，重建读取的是内存 JSON。相同定义与数量不能证明原件身份。

[既有分支验证](2026-12-15-parcel-open.md)覆盖二线 `bcff21965` 的独立判定。一线尚未引入，二线交件 `4b2697a42` 仅补记录。未把二线自测的退出 1 计为独立通过。本次未重跑图形、全量或返修。按[接线决定](../../collaboration/推进/acceptance.md#parcel-delivery)交自然行走、实际取物、跨文件续局及搜索并存路线。真人体验和实机待统一验证，P06 尚未放行。
