# MOD-440 普通与魔兽棋盘的定义选择（工具 tools/mod_440_wild_profile.gd 生成）

同一块棋盘（左 giver → 中 dual → 右 no_wild，giver 给右边一格 +5 伤），同一组 UID，分别按普通 / 魔兽编译。

| 件 | UID | 侧 | 选用 | 基础伤害 | 自身规则 | 附加来源 | 邻接连结 |
|---|---|---|---|---|---|---|---|
| mod440_giver | 1 | normal | combat | 1 | OnSchedule 每 5.0s | applies：[{"apply":"mod440_mark_normal","stacks":1}] | [2] |
| mod440_dual | 2 | normal | combat | 15 | OnSchedule 每 1.0s | applies：[{"apply":"mod440_mark_normal","stacks":2}] | [1] |
| mod440_no_wild | 3 | normal | combat | 7 | OnSchedule 每 1.2s | applies：[{"apply":"mod440_mark_normal","stacks":1}] | [] |
| mod440_giver | 1 | wild | wild | 1 | OnSchedule 每 5.0s | 无 | [] |
| mod440_dual | 2 | wild | wild | 4 | OnSchedule 每 0.8s | applies：[{"apply":"mod440_mark_wild","stacks":3}] | [] |
| mod440_no_wild | 3 | wild | combat | 7 | OnSchedule 每 1.2s | applies：[{"apply":"mod440_mark_wild","stacks":1}] | [] |

## 实战首次命中（种子 3，2 秒）

- 普通：{"2":{"damage":15,"status":{"buff":"mod440_mark_normal","delta":2},"t":10000},"3":{"damage":7,"status":{"buff":"mod440_mark_normal","delta":1},"t":12000}}
- 魔兽：{"2":{"damage":4,"status":{"buff":"mod440_mark_wild","delta":3},"t":8000},"3":{"damage":7,"status":{"buff":"mod440_mark_wild","delta":1},"t":12000}}

## 对照项

- ✓ normal.by_uid：got （见上表） / want 同
- ✓ wild.by_uid：got （见上表） / want 同
- ✓ swap.normal_same：got （见上表） / want 同
- ✓ swap.wild_same：got （见上表） / want 同
- ✓ earlier_copy.normal_unchanged：got （见上表） / want 同
- ✓ earlier_copy.wild_unchanged：got （见上表） / want 同
- ✓ def.unchanged：got （见上表） / want 同
- ✓ board.same_uids：got [[1, 2, 3], [1, 2, 3]] / want [[1, 2, 3], [1, 2, 3]]
- ✓ loads.wild_empty：got true / want true
- ✓ attached.distinct_copies：got false / want false
- ✓ fight.normal.2：got { "damage": 15, "status": { "buff": "mod440_mark_normal", "delta": 2 } } / want { "damage": 15, "status": { "buff": "mod440_mark_normal", "delta": 2 } }
- ✓ fight.normal.3：got { "damage": 7, "status": { "buff": "mod440_mark_normal", "delta": 1 } } / want { "damage": 7, "status": { "buff": "mod440_mark_normal", "delta": 1 } }
- ✓ fight.wild.2：got { "damage": 4, "status": { "buff": "mod440_mark_wild", "delta": 3 } } / want { "damage": 4, "status": { "buff": "mod440_mark_wild", "delta": 3 } }
- ✓ fight.wild.3：got { "damage": 7, "status": { "buff": "mod440_mark_wild", "delta": 1 } } / want { "damage": 7, "status": { "buff": "mod440_mark_wild", "delta": 1 } }
- ✓ fight.giver_silent：got false / want false

共 15 项，不符 0 项
