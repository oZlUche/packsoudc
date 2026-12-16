# QA-Brute-Delay · L1-11 接枝选牌回调（fix-03 r1）

- 来源：未解决区 [QA-Brute-Delay](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Brute-Delay.md)「同一选牌回调的 L1-11 样本」「L1-11 A2 新证据」。与 L1-10 同一缺陷（L1-10 的修复见 PR #1629）；L1-11 从 L1-06 分出，不含那次修复，所以在本分支补同一改法。
- 基线 L1-11 `9d66f44ea`；分支 `fix/QA-Brute-Delay-L1-11-r1` → `collab/p07-l1-11-nature-graft-run-r1`。认领 `3b0aa9ff4`，代码 `ac5aaad3d`。

## 原因

选牌框下附的那一块（大地试摆、猎神分标、太阳借明、自然接枝四处）用抓着这块节点的匿名函数接在长存的 `LevelModule.picked` 上。跳过或关掉选牌框后这块先被释放，连接还留着，下次选牌时引擎报「Lambda capture at index 0 was freed」。

## 改法

与 L1-10 相同：`MapScreen.close_on_pick(lv, box)` 接这块自己的 `queue_free`（`unbind(1)`，一次性），四处都换成它。函数和测试文件 `tests/ui/test_qa_brute_l110_pick.gd`（含 .uid）与 #1629 逐字相同，两边合流时不冲突。不改接枝规则、结算和玩家文字。

## 验证

- `test_qa_brute_l110_pick` 7、接枝流程 57、接枝规则 28、接枝实战 24、猎神流程 52、太阳流程 61、大地试摆 128、字体 42，全部通过。
- 重放：修复前英文中号两条 Lambda 报错；修复后中/英 × 小/中/大六组都退出 0、0 报错。
- 变异：回到匿名函数 2 项失败；去掉一次性 1 项失败。
- 警告：只剩基线 3 条 bake.gd，本单 0。

证据：`docs/reports/testing/evidence/2026-12-16-qa-brute-delay-l1-11/`。
