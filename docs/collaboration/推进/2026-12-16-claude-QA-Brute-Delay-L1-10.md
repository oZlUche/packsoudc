# QA-Brute-Delay · L1-10 选牌回调与英文取帧（fix-03 r1）

- 来源：未解决区 [QA-Brute-Delay](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Brute-Delay.md)「L1-10 重开选牌与英文取帧」两项。
- 基线 L1-10 `d5d6055c4`；分支 `fix/QA-Brute-Delay-L1-10-r1` → `collab/p07-l1-10-brute-delay-run-r1`。认领 `df6ba1c6a`，代码 `96dccb4d9` + `19e18cdc2`。

## 原因

1. 选牌框下附的那一块（大地试摆、猎神分标、太阳借明、蛮神压怒四处）用一个抓着这块节点的匿名函数接在长存的 `LevelModule.picked` 上。玩家跳过或关掉选牌框，这块先被释放，连接却还留着；下次真选牌时调用它，引擎报「Lambda capture at index 0 was freed」。每关一次留一条。
2. 重放工具按句子开头找战记行。英文「生效」句以数字开头，开头只剩「1」，先撞上前面第 1 行（刀的伤害行），停错位置，工具仍退出 0。

## 改法

1. `MapScreen.close_on_pick(lv, box)`：接这块自己的 `queue_free`（`unbind(1)`，一次性）。这块先释放时引擎自动断开；还在时选牌后收起，只一次。四处调用都换成它。不改选牌、结算和任何玩家文字。
2. `_scroll_exact(act)`：取本场这一事件第一行的时刻，拼出战记里的整行（时刻 + 两个空格 + 整句），必须恰好一行完全相等。没找到或不止一行都记失败，工具最后非零退出。

## 验证

- 新测试 `tests/ui/test_qa_brute_l110_pick.gd` 7 项：释放后连接回到原数；关开三次不积累；还在时选牌排队收起且一次性断开；空参数不接。
- 相关套件全部通过：本单 7、压怒流程 44、压怒规则 46、压怒实战 37、猎神流程 52、太阳流程 61、大地试摆 128 + 277、字体 42。
- 变异（`mutate.py`）：回到匿名函数 2 项失败；去掉一次性 1 项失败；时刻错开 → 两处 MISS、退出 1；按旧的句首找（只剩「1」）→ 26 行命中、MISS、退出 1（这就是「前面有含 1 的行」对照）。
- 六组（中/英 × 小/中/大）重放：都退出 0，Lambda 报错 0，「压下」停在第 5 行、「生效」停在第 41 行（整行相等）。修复前英文中号：两条 Lambda 报错，「生效」停在第 1 行。
- 警告：只剩基线 3 条 `tools/field_kit/bake.gd` INTEGER_DIVISION，本单 0。

证据：`docs/reports/testing/evidence/2026-12-16-qa-brute-delay-l1-10/`（six.txt、mutations.txt、mutate.py、before_after.txt、warnings.txt、三张截图）。

L1-11 接枝块是同样的接法，在它自己的分支另交。
