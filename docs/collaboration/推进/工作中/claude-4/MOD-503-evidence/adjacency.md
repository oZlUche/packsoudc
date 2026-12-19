# MOD-503 格阵节点禁邻规则与实际改型（工具 tools/mod_503_lattice_adjacency.gd 生成）

「独立」自己按无序类型对扫边表、自己洗牌同种子重放改型；「原入口」直接跑 LatticeTypeAssigner._enforce_adjacency（固定点、配额、覆盖作为输入，不重跑）。最后交 LatticeTypeRules.validate。

| 情形 | 禁邻对 | 改前 | 冲突边 | 改型过程（独立重放） | 改后 | 已解决 | 残留 | 配额前 → 后 | 最终校验 | 存读 | 对照 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 同型相邻 | [["elite", "elite"], ["shop", "shop"]] | 1 elite 2 elite 3 battle | 1-2 | 轮1 1-2 改 2 试 event → event | 1 elite 2 event 3 battle | 1-2 | — | 1:elite×2 → 1:elite×1 | 通过 | 一致 | 一致 |
| 禁邻对反写 | [["shop", "elite"]] | 1 shop 2 elite 3 elite 4 shop | 1-2 3-4 | 轮1 1-2 改 2 试 search → search；轮1 3-4 改 4 试 battle → battle | 1 shop 2 search 3 elite 4 battle | 1-2 3-4 | — | 1:elite×1 1:shop×1 2:elite×1 2:shop×1 → 1:shop×1 2:elite×1 | 通过 | 一致 | 一致 |
| 两端固定 | [["spawn", "elite"]] | 1 spawn 2 elite 3 battle | 1-2 | 轮1 1-2 两端固定跳过 | 1 spawn 2 elite 3 battle | — | 1-2 | 1:elite×1 → 1:elite×1 | adjacent：1（spawn）与 2（elite）挨着 | 一致 | 一致 |
| 终点端固定改起点 | [["elite", "elite"]] | 1 elite 2 elite | 1-2 | 轮1 1-2 改 1 试 battle → battle | 1 battle 2 elite | 1-2 | — | 1:elite×1 2:elite×1 → 2:elite×1 | 通过 | 一致 | 一致 |
| 只有一个合法替代 | [["elite", "elite"], ["battle", "battle"], ["search", "battle"], ["event", "battle"]] | 1 elite 2 elite 3 battle | 1-2 | 轮1 1-2 改 2 试 battle/random → random | 1 elite 2 random 3 battle | 1-2 | — | 1:elite×2 → 1:elite×1 | 通过 | 一致 | 一致 |
| 所有替代仍冲突 | [["elite", "elite"], ["battle", "battle"], ["search", "elite"], ["event", "elite"], ["random", "battle"]] | 1 elite 2 elite 3 battle | 1-2 | 轮1 1-2 改 2 试 random/battle/search/event → event（仍冲突） | 1 elite 2 event 3 battle | — | 1-2 | 1:elite×2 → 1:elite×1 | adjacent：1（elite）与 2（event）挨着 | 一致 | 一致 |
| 连续相邻链 | [["elite", "elite"], ["shop", "shop"]] | 1 elite 2 elite 3 elite 4 elite 5 shop 6 shop | 1-2 2-3 3-4 5-6 | 轮1 1-2 改 2 试 battle → battle；轮1 3-4 改 4 试 event → event；轮1 5-6 改 6 试 battle → battle | 1 elite 2 battle 3 elite 4 event 5 shop 6 battle | 1-2 2-3 3-4 5-6 | — | 1:elite×4 2:shop×2 → 1:elite×2 2:shop×1 | 通过 | 一致 | 一致 |
| 单向边只查顺向邻居 | [["elite", "elite"], ["battle", "elite"]] | 1 elite 2 elite | 1-2 | 轮1 1-2 改 2 试 battle → battle；轮2 1-2 改 2 试 battle → battle；轮3 1-2 改 2 试 battle → battle | 1 elite 2 battle | — | 1-2 | 1:elite×1 2:elite×1 → 1:elite×1 | adjacent：1（elite）与 2（battle）挨着 | 一致 | 一致 |
| 改型后配额不足 | [["elite", "elite"]] | 1 elite 2 elite 3 battle | 1-2 | 轮1 1-2 改 2 试 search → search | 1 elite 2 search 3 battle | 1-2 | — | 1:elite×2 → 1:elite×1 | quota：第 1 层有 1 个 elite，配额是 2～2 | 一致 | 一致 |

## 正式沙漏图

| 种子 | 固定点 | 生成后禁邻残留 / 校验 | 注入同型精英的点 | 改型过程 | 已解决 | 残留 | 配额前 → 后 | 改后校验 | 对照 |
|---|---|---|---|---|---|---|---|---|---|
| 5039 | 8 个，类型都对 | — / 通过 | [4, 8, 6, 9] | 轮1 4-8 改 8 试 chest → chest；轮1 6-9 改 9 试 battle → battle | 4-8 6-9 9-11 | — | 0:elite×1 0:shop×1 10:elite×1 1:elite×2 2:elite×1 3:elite×1 3:rest×1 5:elite×1 7:rest×1 7:shop×1 → 0:elite×1 0:shop×1 10:elite×1 1:elite×1 3:elite×1 3:rest×1 5:elite×1 7:rest×1 7:shop×1 | 通过 | 一致 |
| 5040 | 8 个，类型都对 | — / 通过 | [2, 7, 4, 8] | 轮1 2-7 改 7 试 random → random；轮1 2-8 改 8 试 search → search | 2-7 2-8 4-8 | — | 0:elite×2 1:elite×2 3:rest×1 3:shop×1 6:elite×1 7:rest×1 7:shop×1 → 0:elite×2 3:rest×1 3:shop×1 6:elite×1 7:rest×1 7:shop×1 | 通过 | 一致 |

两轮重放逐字一致：是。

观察（不改宿主，交主 Codex）：
- 所有候选都冲突时，点停在最后试的那个候选上（不还原原类型），冲突边仍残留，类型分配照常返回成功，只有最终校验能发现。
- 候选合法性只看这个点顺向能到的邻居：单向边终点端的点被改成仍与起点冲突的类型也算合法，三轮每轮都「改了」同一点，残留到校验。
- 改型不查配额：精英改成自由类型后这一层的精英可能低于配额下限（改型后配额不足例），同样只在最终校验报出。
- 禁邻对按无序比，反写的对照样生效。

不一致 0 组。
