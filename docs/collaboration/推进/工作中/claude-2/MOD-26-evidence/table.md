
## 取数（上限 48）

| 情形 | 实格 | 负重 | 探头 | 行 | 级 | 概率 |
|---|---|---|---|---|---|---|
| 轻装一格有探头 | 1 | 40 | 1 | light | 0 | 85% |
| 探头 3 点 | 1 | 40 | 3 | light | 0 | 85% |
| 两件单格轻装无探头 | 2 | 40 | 0 | light | 0 | 60% |
| 57 | 1 | 57 | 0 | light | 0 | 75% |
| 58 | 1 | 58 | 0 | strain | 1 | 65% |
| 76 | 1 | 76 | 0 | strain | 1 | 65% |
| 77 | 1 | 77 | 0 | heavy | 2 | 50% |
| 105 | 1 | 105 | 0 | heavy | 2 | 50% |
| 106 | 1 | 106 | 0 | heavy | 3 | 50% |
| 关闭负重 | 1 | 40 | 0 | strain | -1 | 65% |
| 无效容量 | 1 | 40 | 0 | strain | -1 | 65% |
| 空手 | 0 | 40 | 0 | light | 0 | 0% |

85% 取样：84 成，85 败

## 开关前后（同一样例种子）

| 步 | 结果 | 理由 | 抽取次数 | 余量 | 保留物 | 遭遇 | 阶段 |
|---|---|---|---|---|---|---|---|
| 开着取一张预览 | 通过 |  | 0 | 2 | salve | 1 | page |
| 关后交旧预览 | 拒 | mod26:off | 0 | 2 | salve | 1 | page |
| 关后新预览 | 拒 | mod26:off | 0 | 2 | salve | 1 | page |
| 关后照常偷取 | 通过 |  | 0 | 1 | salve | 1 | picking |
| 开回后交旧预览（之后又偷了一件） | 拒 | mod26:stale | 0 | 1 | salve, bandage | 1 | page |
| 开回后交新预览 | 通过 |  | 1 | 1 | salve, bandage | 1 | escaped |
| 关后重发已锁定的 | 通过 |  | 1 | 1 | salve, bandage | 1 | escaped |
| 结清 | 通过 |  | 1 | 1 | salve, bandage | 1 | escaped |
| 再结清 | 拒 | mod26:settled | 1 | 1 | salve, bandage | 1 | escaped |
| 两次读回后重发 | 通过 |  | 1 | 1 | salve, bandage | 1 | escaped |
| 重入同敌 | 通过 |  | 1 | 1 | salve, bandage | 2 | page |
| 新遭遇交上一遭遇的预览 | 拒 | mod26:stale | 1 | 0 | salve, bandage, shortsword | 2 | page |
| 新遭遇交新预览 | 通过 |  | 2 | 0 | salve, bandage, shortsword | 2 | fight |

调用记录：[["submit","c1:0","mod26:off"],["submit","c1:0","mod26:stale"],["submit","c1:0",""],["submit","c1:0",""],["settle",1,""],["settle",1,"mod26:settled"],["submit","c1:0",""],["submit","c1:0","mod26:stale"],["submit","c2:1",""]]

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
