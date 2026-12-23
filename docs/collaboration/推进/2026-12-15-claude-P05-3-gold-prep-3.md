# 2026-12-15 · Claude · P05-3 金档准备（三）：大魔导杖 B10 实卖实炼对照（隔离规则，金档仍关）

回 [tasks.md「P05-3 金档准备 · 下一步」](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/tasks.md)（main `1f5e0d58e`）。分支 `collab/p05-3-purple`，PR [#1354](https://github.com/oZlUche/packsoudc/pull/1354)，代码 `a4f1f760d`（只有测试）。**正式配置没改，金档仍关。**

## 做了什么

新增 `test_p05_gold_prep.run_b10`，在提案规则下跑（金档开、门槛 extracted、宝石格必须实物），跑完恢复正式配置。

- **四圈：** 大魔导杖 × 混料（只放紫晶柱，秘银锭和木头格用尘补）/ 全真料 × 基地真卖（`GameFlow.sell_item`）/ 炼金台真炼（`Alchemy.dissolve`）。每圈都是「在仓真料 → 走 `GameFlow.standard_craft` 造一把 → 卖或炼」。
- **独立手算预期（`_hand_cycle`）：** 先于实际算出账，不读报价，也不读实际结果。
  - 工钱：配方 funds。
  - 尘补：点名材料按基础价，材料格取能顶格的最便宜一件。
  - 卖：实例价值 × 卖价比，向下取整。
  - 炼：实例价值 × (1 − 损耗)，再按成品封顶。
  - 扣掉的实物：按配方逐行。
- **断言顺序：**
  1. 实际账（金、尘、每种实物，Ledger 快照差）= 手算账。
  2. 由手算账判定：至少有一种资源减少。
  3. 手算账没有增加时，断言实际账也没有增加。
  4. 手算账有一种货币增加时，走反向兑换：拿增加的那种货币，按 EconomyCheck 全部路线里最好的兑换率，换回减少的货币和扣掉的实物，所需量要大于增加量。复用 `test_p05_purple_batch` 的 `_best_rate`、`_restore_cost`。
- **反例：** 在实际账上加一个意外增项（多一件成品），断言它和手算账对不上，并且确实被判为有增加。这证明意外增项能让断言失败。
- **词条：** 混料的成品没有词条，全真料的成品带初始词条。

复用的东西：材料格取法、扣料账、手算尘价都来自 `test_p05_purple_batch`；准备（二）的种子 86 路线和卷轴帧不动。

## 命令与结果

隔离 XDG 与 TMPDIR，Godot 4.7.1：

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /test_p05_gold_prep     # 含 UI，136 项，退出 0
bash tools/warnings.sh                                                                 # 共 0 条
GODOT=/usr/local/bin/godot bash tools/test.sh --full                                  # 在 a4f1f760d 上：通过 62503 项断言，457 个套件，非预期 ERROR 0，EXIT=0
```

## 未覆盖

- 正式开金档后，在实际配置上验证 B5、B10 和图形：等紫档放行。
- 真人：待统一验证。
