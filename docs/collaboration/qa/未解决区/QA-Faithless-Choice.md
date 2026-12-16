# QA-Faithless-Choice · 足额后仍可消耗偷袭

2026-12-16 · 待修订与补验 · P07-1T [#1519](https://github.com/oZlUche/packsoudc/pull/1519) `623894f380bc345ffced5a423563577c048fa19d` · [开发记录](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T.md) · [裁定](../../推进/acceptance.md#faithless-choice) · [主线实测](../../../reports/testing/2026-12-16-faithless-choice-and-earth-avoid.md)

## 证据与影响

[报价表](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/table.md) 在原价 30、两件各 18 时，关开讨价都应付 0。主线重新生成一致。[演练判定和支付](https://github.com/oZlUche/packsoudc/blob/623894f380bc345ffced5a423563577c048fa19d/core/run/faith/p07_faithless_choice.gd#L614-L682) 没按实际差额阻止开启，名义抵价为正时成交仍减一次。开发方提出，主线已核表和代码，双件 UI 成交由检验线复现。限本演练及其复用路径，未证实正式游戏损失。

## 请修复线程与排查 Codex 接手

1. 两牌在手、有剩余偷袭，原价 30。放陶俑 18，谈判多抵 7，应付 5，主动讨价后 0，允许成交只扣一次，明确只省 5。加细毛皮 18 时已足额，即使先开讨价也应自动关并提示；再拿回一件要手动重开。无谈判且托盘足额、谈判后刚好足额、比例取整为零也不能白扣。保留理论比较值，检查实际支付与资源。
2. 覆盖读档带旧开关、换物、取消、拒绝、旧回调、同价先后与重放、次数变化。交 UI 操作前后、钱包、物品、余次和事件身份。避免改到开发分支，由独立修复线交可复用版本给 L1-04。
3. [英文大号第 13 帧](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/p07_1t_en_large_13_haggle_on.jpg) 首屏付钱键只露上沿。补滚动、焦点、实际点击、已选深色托盘件可读性与已有档隔离。01S4 正式名「佯退」，字表缺「佯」，演练暂用「假退」。正式展示前核对字体、双语与原 ID，缺字按既有字体流程处理。真人实机另列。
