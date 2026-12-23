# QA-Recovery-Hints · 最后一次机会的提示时机

## 2026-12-15 · 主线修订，按此接续

**#1466 `085ff7045`，提示时序补证。** [主线定向与六组画面](../../../reports/testing/2026-12-15-parcel-clues.md)。日志已是 `PHASE 1`（ON_MAP），结案图仍见「挑一个出生点」或「Pick a starting point」。[截图工具](https://github.com/oZlUche/packsoudc/blob/085ff7045/tools/p06/parcel_trip_shot.gd#L70-L111) 直接开局并在第 50 帧拍结案，第 60 帧拍询问，第 75 帧拍拾取。[开发截图对照](https://github.com/oZlUche/packsoudc/blob/085ff7045/docs/reports/testing/evidence/2026-12-15-p06-4-r2-trip/p06_trip_en_large_3_case.jpg)。尚不能断定是实际操作问题。

请对照正常出发页选点与工具直开，观察提示自然退场后再到点、开包和返回地图。若仅回放过快，调整工具取图时机，不为截图改游戏。若实际操作仍有过期提示，交修复线处理。确认取消保留圈签、成功后回图无需再走一步就清圈签和悬停，普通搜索可用。真实遮蔽、边缘缩放和非零风险另补，沿用本单。

停止 [#1444](https://github.com/oZlUche/packsoudc/pull/1444) `691eec570` 及前版 的末次、次数、无位置通知和轻提示。等 [4 r2](../../推进/发布/P06-4.md#recovery-copy) 接入后核对无能力、异图、无点、已开均无提前提示，协会调查与结案按真实位置分级。到点确认和取消、常规搜索用尽后仍可开启，中英三档无泄露。

## 原记录，仅供对照

[修复候选 #1444](https://github.com/oZlUche/packsoudc/pull/1444) `f3cbb5f50` 已提交提示时序，按[设计裁定](../../推进/发布/P06-4.md#recovery-copy)续作，交修复 Claude 和排查 Codex。来源 [P06-4](../../推进/发布/P06-4.md) · [#1413](https://github.com/oZlUche/packsoudc/pull/1413) · `81de694e5d18295bd7fe36303c1b8639fccab5b7` · [主线实测](../../../reports/testing/2026-12-15-recovery-hints.md)。影响同章末次说明和线索可见性，没有证据表明此处误扣机会或丢失物品。与旧档、原件归属、到期凭据各单分开处理。

## 已见与待核

- 中英三档出发页均在地图生成前就说「本趟仍可取回，离开本章后到期」。[出发文案](https://github.com/oZlUche/packsoudc/blob/81de694e5/core/text/ui_text.gd#L1003-L1010)仅多次机会说明放不下不扣。[选择文案](https://github.com/oZlUche/packsoudc/blob/81de694e5/core/run/p06/recovery.gd#L217-L234)只看同章剩余次数。
- [放置](https://github.com/oZlUche/packsoudc/blob/81de694e5/core/run/p06/recovery.gd#L82-L98)可能返回 no_location，仍在等待。[地图提示](https://github.com/oZlUche/packsoudc/blob/81de694e5/core/run/p06/recovery.gd#L255-L260)找不到节点就返回空。[原测试](https://github.com/oZlUche/packsoudc/blob/81de694e5/tests/run/test_p06_recovery.gd#L93-L111)只在余三次构造无落点。末次无落点的整局表现尚待复现。

## 处理与复测

1. 合法历史、同章 waiting 余一次或多次，出发前只报原章、物品和剩余次数。成功出发且本趟明确 no_location 时，地图可操作后轻提示一次「这趟没有穿甲锥的线索。仍可寻找 1 次。」按实际物品和剩余数替换。线索数组仍空，不出标记、到期警告或模态窗。只消费本次出发的确定结果，刷新、读档和下一局不能重播旧消息。核对状态仍 waiting，次数、历史和物品不变，离章、存读后下次仍可找。不要为了说明结果改存档或追索机制。
2. 对照同章成功放置，active 余零且未取才说最后一次及未取离章后果，余多次只有常规线索。读档恢复相同落点，不重扣。到点未拿不算安全带出，拿走消标，允许后续托付。对照异章、关闭开关、已取、无记录、失败回滚及紧接下一趟，不能串用上次结果。
3. [截图工具](https://github.com/oZlUche/packsoudc/blob/81de694e5/tools/p06/hint_shot.gd)清弹窗后手动显示线索。补查真实首次展开与选牌、教学同时出现时的可见性，及末次读档后查看。记录版本、命令、退出码和缺口。
4. 按发布卡逐项核对 depart、depart_other、hint_last、found 和账单 lost_pack_fmt、lost_pack_pending、lost_pack_invalid。保留数字与行动提示，去掉对下趟一定出现、只有撤离才保住和未知去向已成定局的暗示。与 [QA-Loss-Ledger](QA-Loss-Ledger.md) 协调同一处账单，沿用已有暂缓语义。覆盖中英三档、单复数与长名称。用真实状态、可见提示及反例共同判定，不锁死整句话，也不只比较同一翻译键。

以上取代原第 1 条要求玩家看到「未放置、不扣次」的措辞。保留原无落点不出线索、合法扣次、跨趟恢复及旧版失败对照。修复线沿用原 PR，复测与归档由检验线处理。主线只裁定设计，未复测修复候选。
