# QA-Nature-Graft · L1-11 英文战记与选牌用词（fix-03 r1）

- 来源：未解决区 [QA-Nature-Graft](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Nature-Graft.md)「12 月 16 日 · L1-11 A1 英文战记与选牌」。依据 [acceptance#hide-graft](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/%E6%8E%A8%E8%BF%9B/acceptance.md#hide-graft) 第七条：新生用 Rebirth，接枝用 Graft。
- 基线 L1-11 `9d66f44ea`；分支 `fix/QA-Nature-Graft-L1-11-Rebirth-r1` → `collab/p07-l1-11-nature-graft-run-r1`。认领 `bef4ba8ec`，代码 `9cb7ed5a4`。

## 原因

1. L1-11 接枝那几句英文把「新生」写成了 Renewal。Renewal 是「回春」（REGEN_HP 轴）的英文名，所以同一笔治疗在相邻两行一会儿是 Rebirth（自然信仰原有的战记），一会儿是 Renewal。
2. 英文截图左侧的中文「图例」来自截图工具：出发建好地图后才切英文，图例标题建图时就定下了。正常英文启动不会这样。

## 改法

- `P07NatureGraftRunText`（战记 4 句）和 `P07NatureGraftRun`（试用说明、上次线索、预览、上一场 6 句）的英文：新生一律写 Rebirth。层数沿用游戏里已有的写法「45 Rebirth」「22 Wither」，不带 stacks，1 层时也通顺（如「you keep 1 Rebirth and the foe gets 1 as Wither」）。中文、内部键、数值不变；回春的 Renewal 不动。
- `tools/p07/p07_nature_graft_run_shot.gd`：建好游戏（读设置）后、出发前就定语言。放在建游戏之前不行，读设置会把语言改回中文。

## 验证

- `test_p07_nature_graft_run` 30（原 28，+`run_text_rebirth`：两张文案表没有 Renewal 和 stacks，凡是写新生的都写 Rebirth；转出、没接住、没有对象、预览的 1 层英文整句）、接枝流程 57、实战 24、接枝规则 175、字体 42，全部通过。
- 5 个变异都失败（`mutations.txt`）。
- 六组重放都退出 0，日志里没有 Renewal；英文帧图例为 Legend（修复前为「图例」）。
- 警告：只剩基线 3 条 bake.gd，本单 0。

## 另见（未改）

- 其他 p07 截图工具（猎神、太阳、大地试摆等）同样在出发后才切语言，英文帧也可能留中文图例。不在本单范围，留给检验线按需处理。
- 图例标题建好后不随语言刷新。玩家若能在局内切换语言，也会看到旧语言；这一点未核，交检验线判断。

证据：`docs/reports/testing/evidence/2026-12-16-qa-nature-graft-l1-11-rebirth/`。
