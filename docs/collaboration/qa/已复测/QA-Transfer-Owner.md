# QA-Transfer-Owner · 来源 UID 同时归属两处仍可付费转移

2026-12-15 · [独立复测通过](../../../reports/testing/2026-12-15-qa-batch4.md)。72f063ff9 后在 a60b4a2d9 核对棋盘、第二页、待领奖励和取价后新增冲突均拒绝。同名不同编号只少指定件。

## 原记录

高优先，待 Claude 修复线程认领。暂缓归属冲突档的整件消耗。正常档自发复制未确认。[交接 #1388](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730680763) · collab/p05-6-transfer，服务基线 1fe3f8ff9，复现 6117448fd。两版间报价加了位置，归属检查没变。[6A 归属规则](../../推进/P05-6-transfer.md)。

1. 在 test_p05_transfer 用 _shield 建蓝色 loot 两槽鸢盾 flat 1、edge 1 和钢圆盾 flat 1、room 2。放仓库首面，金尘各 1000，计数为零。另建同状态钢圆盾，令 UID 与来源相同，放入 8×6 棋盘。另一组仅把副本放仓库第二页。分别 save_meta 后重读，确认两处编号相同。
2. 以 _quote(f, 鸢盾编号, 1, 来源编号, 1) 取 key，调用 GameFlow.transfer_affix 同参数加 key，再读。预期预览与提交拒绝，物品、余额、计数和磁盘不变。
3. [board 与 page](../../../reports/testing/evidence/2026-12-15-qa-joined/conflict.txt)均返回空拒绝原因。余额 980/990，加工和转移各记一次，鸢盾获得 room 2。编号 5 仍在棋盘，另组编号 8 仍在仓库。重复编号由测试预置，风险是归属不明仍执行了不可逆消耗。

请在 [item_why、pair_why](https://github.com/oZlUche/packsoudc/blob/6117448fd/core/meta/affix_transfer.gd#L81-L144) 和[移除前](https://github.com/oZlUche/packsoudc/blob/6117448fd/core/meta/affix_transfer.gd#L245-L262)确认双方均唯一归属仓库。反向换目标重复、报价后才出现冲突也应零变化。同定义不同 UID 正常成交一次。勿自动删重。[运行方式和范围](../../../reports/testing/2026-12-15-qa-joined.md)，修复 PR、SHA 和复测待回填。
