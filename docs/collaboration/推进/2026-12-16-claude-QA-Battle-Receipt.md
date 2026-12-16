# QA-Battle-Receipt r1 · 跨场晚到回执按结算身份入账（fix-06）

2026-12-16 · [原单](../qa/未解决区/QA-Battle-Receipt.md) · [认领记录](../qa/工作中/fix-06/QA-Battle-Receipt-r1.md) · 基线 #1648 `946767ff8` → `fix/QA-Battle-Receipt-r1` → `collab/p07-l1-15-battle-receipt-r1`

## 原因

- 正式路径严格同步：`NodeEvents.fight_content`/`smite_pending_battle` 先发 `battle_finished`（RunState 里 `P07BattleReceipt.open` 锁一笔），紧接 `_settle_won → _pay_battle_reward` 发 `battle_paid`。两处是全部打赢入口，中间无 await。
- 但 `pay()` 不知道钱属于哪一场，只按「最近锁定 + 节点」填；不符时还会现建一笔。构造的跨场旧回执因此可覆盖同点第二场（40 顶掉 17），异点多建一行。
- 取帧工具在两帧刷新前打印 STEP，日志 115 与截图 105 不同帧。

## 改动（代码 `cf07e13c3`）

- `core/run/run_state.gd`：打赢锁账后把结算身份挂到 `events.last_battle["receipt"]`（只在本局有账时）。
- `core/run/node_events.gd`：`battle_paid` 的数据多带 `receipt`（取自本场 `last_battle`）。旧消费者不读这个键。
- `core/run/p07/p07_battle_receipt.gd` `pay()`：带身份 = 只认这一笔；找不到、点不对、已入账一律拒收。不带身份 = 只认最近一笔、同点、未入账。删去「现锁一笔再填」，支付不再建账、不切当前笔。
- `tools/p07/p07_battle_receipt_shot.gd`：等两帧后再读行并打印 STEP，多打一列 `balance`，与截图同帧。
- 不改玩家文字、A2 布局、其他卡，不写钱包。

## 自测

- 新增 `tests/run/test_qa_battle_receipt_late.gd` 47 项：真实回执带本场身份；同点/异点 × 第二场结算中/已入账四组（旧 40 晚到被拒、不多行、当前和页面仍是第二场、第一笔原样、第二场 17 照常入账、日志 17、离开页不重亮、钱包不动）；不带身份/错身份/点不对均不建账。
- `HOME=TMPDIR=/tmp/grc bash tools/test.sh --related battle_receipt`：3 套件 125 项，EXIT 0，SCRIPT ERROR 0（[输出](../../reports/testing/evidence/2026-12-16-qa-battle-receipt/tests_after.txt)）。
- 还原 `p07_battle_receipt.gd` 跑新套件：18/47 失败，EXIT 1（[输出](../../reports/testing/evidence/2026-12-16-qa-battle-receipt/tests_before_fix.txt)）。
- `bash tools/warnings.sh`：共 3 条，均为基线已有的 `tools/field_kit/bake.gd` INTEGER_DIVISION，本分支无新增。
- 取帧工具 zh 大号 EXIT 0：`STEP spent … balance=105` 与截图一致（[STEP 行](../../reports/testing/evidence/2026-12-16-qa-battle-receipt/shot_zh_large_steps.txt)）。

## 未测 · 待统一验证

全量 `tools/test.sh --full`；英文与中小字号取帧；合流版 7/8/9 列、1280×800/720、拖放、全部拾取、逃跑偷取接入后重入只付一次（原单列给检验线）。
