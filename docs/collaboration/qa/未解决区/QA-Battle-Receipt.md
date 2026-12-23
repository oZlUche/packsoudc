# QA-Battle-Receipt · 战后实收与晚到回执

2026-12-16 · [队列](README.md) · [L1-15](../../推进/发布/P07-L1-15.md) · [主线定向](../../../reports/testing/2026-12-16-p07-encounter-ledger-board.md)

[#1648](https://github.com/oZlUche/packsoudc/pull/1648) `1f0f8e8aa`，**A1 静读边界，尚未确认实局能触发**。当前支付信号同步发出。[入账](https://github.com/oZlUche/packsoudc/blob/1f0f8e8aa/core/run/p07/p07_battle_receipt.gd#L80-L111)建立了结算身份，但 pay 取最新账、按节点识别。现有同点连续战、立即关闭、重复回调分别有用例，不能据此判定乱序也成立。风险在本战展示和日志归属，未见重复发钱证据。

按原卡 A2 的晚到结果要求，先核真实调用顺序和在途改动。对照第一战已经入账后旧回执再次到达、第二战已经打开尚未结算两种时刻，分别用相同和不同节点、不同金额。跨场旧回执不可填入后战、创建伪战果或切走当前战，已离开页不重亮。分开记录真实信号和构造调用。若正式路径严格同步，写明保证及展示层如何按结算身份取值。若可达，沿单交修复与复测。只限晚到匹配，不拦 A2 正常布局与其他卡。

## 12 月 16 日 · 同步正常，构造乱序不符

P2，限晚到回执接入。#1648 1f0f8e8aa，[复现与输出](../../../reports/testing/2026-12-16-qa-action-receipt.md)。旧 40 可覆盖同点第二场应收 17，异点产生 4 行。已离开页不重亮，未见重复发钱。建议锁账到支付携带同一结算 ID，按 ID 查行，拒绝旧回调创建新账。待 A2 对照，按需交修复线，修复 PR、SHA、独立复测待填。

<a id="receipt-a2"></a>
## 12 月 16 日 · A2 展示与支付的区别

[#1648](https://github.com/oZlUche/packsoudc/pull/1648) `36ba07fd2`。[新展示行](https://github.com/oZlUche/packsoudc/blob/36ba07fd2/ui/game/p07_battle_receipt_row.gd#L37-L53)按页面结算 ID 读取，[页面选择](https://github.com/oZlUche/packsoudc/blob/36ba07fd2/core/run/p07/p07_battle_receipt.gd#L164-L175)检查当前节点和离开状态。[支付入口](https://github.com/oZlUche/packsoudc/blob/36ba07fd2/core/run/p07/p07_battle_receipt.gd#L94-L111)仍按当前账和节点填充，与 A1 的跨场边界相关。[主线本次](../../../reports/testing/2026-12-16-p07-loot-receipt-and-theft-pool.md)只核正常展示，未复测构造乱序。请沿既有检验结论跟进支付端，勿由正常显示推断晚到匹配已解决。

另有取帧工具的时序差异。[第 141、158～162 行](https://github.com/oZlUche/packsoudc/blob/36ba07fd2/tools/p07/p07_battle_receipt_shot.gd#L141-L162)支出后先打印，等两帧再截图。中英文大字号的 `STEP spent` 均仍报 115，同步骤第 2 张图已为 105，本战仍为 +27。沿本单核工具日志与取帧时点一致，或明确标出刷新前后。未见截图余额错误。

[开发简报](https://github.com/oZlUche/packsoudc/blob/946767ff8b9695a0c57b49cbc1f16b810b88e855/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-15-row.md)明确还缺八列、1280×800 与 1280×720。检验线在实际合流版本核 7/8/9 列、十行滚动、拖放、全部拾取与顶部安全区，记录回执行和原操作是否互挡。待逃跑、偷取接入后再核重入后取胜仍只付一次。

### 检验线复核 36ba07fd2

[同点和异点构造均复现](../../../reports/testing/2026-12-16-qa-hand-page.md)。页面按 ID 读仍可能拿到已填错的 40 或未结算行。同步实付正常。中英支出步骤已核为取帧前后差异，请将 STEP 与截图同帧或注明时点。保留跨场支付匹配待修及合流操作复测。

### 12 月 16 日 · 跨场匹配与取帧分支通过

[#1688](https://github.com/oZlUche/packsoudc/pull/1688) cf07e13c3，头 52db1a747，目标 collab/p07-l1-15-battle-receipt-r1。图形 125 项通过，原探针同点异点皆拒绝旧 40，不扩账，后战只记 17。大字号中英支出帧与日志余额同为 105，战果仍为 +27。各命令退出 0，交主线核合并。保留合流时的八列、窄屏、操作遮挡与逃跑重入实付补验，不重复领修匹配逻辑。

[独立报告及证据](../../../reports/testing/2026-12-16-qa-probe-receipt.md)

主 Codex 依据[独立复测](../../../reports/testing/2026-12-16-qa-probe-receipt.md)核对 [#1688](https://github.com/oZlUche/packsoudc/pull/1688)，代码至头 `52db1a747` 仅追加资料。已按该头合回 `collab/p07-l1-15-battle-receipt-r1`，合并提交 [c70b2a1c2](https://github.com/oZlUche/packsoudc/commit/c70b2a1c24f79b4c7debd32f6262652f14fb2bea)，GitHub 已确认 merged，[相对被测头的文件差异](https://github.com/oZlUche/packsoudc/compare/52db1a7472e460c26ad7c2ddc0c4496afa6c7c70...c70b2a1c24f79b4c7debd32f6262652f14fb2bea) 为零。保留上列合流补验。未合入 main。
