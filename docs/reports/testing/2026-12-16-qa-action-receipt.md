# 共享次数与战后实收的独立检查

2026-12-16 · 以 main 25df4ff1a → a0a020562 [#1651](https://github.com/oZlUche/packsoudc/pull/1651) 为交接差异。仅文档变化，队列 27 → 29，已复测目录无变动。#1516、#1541、#1547 仍开放，#1588、#1597、#1600 分项证据仍对应原头。没有据此认定合流或阶段放行。

**P05-7 继续暂缓。** [主线裁定](../../collaboration/推进/acceptance.md#craft-b9)要求旧确认失效。#1601 代码 a6bc6caf0、头 97235f879 不变。[#1650](https://github.com/oZlUche/packsoudc/pull/1650) 9f9d5dcab 的预览滚动方案 A 已获准，尚待 fix-01 合入同一候选。以新 SHA 接续 B9 和六档图形，未重复旧全量。

## 方法

Godot 4.7.1.stable.official.a13da4feb，三个 PR 分开导出、各自独立 HOME。#1642 复用已导入的同版测试副本，只运行新增探针。#1647、#1648 各执行 `godot --headless --import` 退出 0。将[证据目录](evidence/2026-12-16-qa-action-receipt/)中对应 PR 号的 check.gd.txt 与 control.gd.txt 去掉 .txt，在对应项目根分别执行 `godot --headless -s <探针绝对路径>`，输出依次为 out.txt 和 control.log.txt。退出 1 表示探针发现不符。无超时或脚本错误，无跳过分支，独立探针无套件覆盖率统计。#1648 有 ObjectDB、资源占用退出清理日志。未跑阶段全量、真人或实机。

| 候选 | 主探针 / 对照退出码 | 核对结果 |
|---|---|---|
| [#1642](https://github.com/oZlUche/packsoudc/pull/1642) cc1de5f5b，头 164e27536 | 1 / 0 | 同号换动作、观察 2 改 1，当场和状态重建后均错误返回成功，4 处不符。换敌后拒绝旧请求。 |
| [#1647](https://github.com/oZlUche/packsoudc/pull/1647) 086f5c2b3 | 1 / 0 | 原始探针 8 处不符，其中 2 处为模拟物品变化，按下文排除。跨敌新遭遇正确拒绝。 |
| [#1648](https://github.com/oZlUche/packsoudc/pull/1648) 1f0f8e8aa | 1 / 1 | 同点、异点乱序均错配，另验旧页已离开不会重亮，但后战显示旧金额。 |

## QA-Action-Ledger

- 首次查空，写成功时版本 1→2、余次 3、手序 0。写失败时 attempt 仍回 empty 和新态，预期 X_WRITE 和旧态。演练层 fail_next 下 _take 保住自身旧态，但交给窗口的结果携带新态，_result_text 依据 why 显示空池。原号重试能成功记录查空。模拟写失败，未见实际坏档。
- 次数账首次偷取后剩 2 次。同号换迎战或改手序，原态和 JSON 往返都回旧 pick 成功。升级先选 light_step，重读后同号改 case_mark 仍成功回 light_step。状态均未重复扣次或发牌。原样重发或只换模拟命中结果应回第一次。探针把 item 从 x 改 y 也列为失败，但该字段是演练抽取结果，依[第 4 条](../../collaboration/推进/acceptance.md#action-a2)不据此认定换目标。真正换敌后两支均返回 stale。
- 选择窗按新操作递增请求号，次数演练正常重发沿用原请求。异动作同号由模块调用构造，未证明正常按键可达。修复时区分操作身份和模拟结果，保留原样重发与跨敌负例。

## QA-Battle-Receipt

种子 51，真实战斗金币 88→128，实收 40。NodeEvents 在 wallet.earn 后同步发 battle_paid，RunState 直接连接，首次重复 pay 被拒。随后手动打开第二笔，依次交旧 40、构造新 17。第二笔未实际执行钱包支付，余额始终 128。

- 同节点第二笔被旧 40 填入，17 被拒。异节点旧 40 切换当前账，新 17 又另起一笔，两场共 4 行。
- 另从第一场未填就离开开始，同点开第二笔，注入迟到 40。按第一笔 ID 读 gain=false、不能重亮，第二笔却 gain=true、got=40。按 ID 读取无法纠正支付时已填错行。
- 仅构造延迟回调复现，未发现真实同步路径乱序或重复发钱。接异步前应按结算身份匹配，保留同步对照。A2 到达后复核显示和日志归属。
