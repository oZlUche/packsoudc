# MOD-436 按层效果的取值来源与优先级（工具 tools/mod_436_source_stacks.gd 生成）

候选值互异：反应 7、状态层 5、施加增量 3、缺省 1。四种按层效果：伤害 1 点 / 对手轴 +1 / 对手探针状态 1 层 / 自己耐力 −1，各乘量；同一上下文连跑两次。

## 构造矩阵

| 组合 | 实战可达 | 期望（来源） | 反推的量 | 第 1 次 伤/轴/状态/耐力 | 第 2 次 | 一致 |
|---|---|---|---|---|---|---|
| 全部候选，反应正（只能构造） | 仅构造 | 7（reaction） | 7 | 7/7/7/-7 | 7/7/7/-7 | ✓ |
| 反应正，无状态无事件（真实反应的上下文） | 是 | 7（reaction） | 7 | 7/7/7/-7 | 7/7/7/-7 | ✓ |
| 反应零，状态来源 + 施加事件 | 是 | 5（buff） | 5 | 5/5/5/-5 | 5/5/5/-5 | ✓ |
| 反应负（只能构造） | 仅构造 | 5（buff） | 5 | 5/5/5/-5 | 5/5/5/-5 | ✓ |
| 反应正 + 施加事件（只能构造） | 仅构造 | 7（reaction） | 7 | 7/7/7/-7 | 7/7/7/-7 | ✓ |
| 状态来源，无事件 | 是 | 5（buff） | 5 | 5/5/5/-5 | 5/5/5/-5 | ✓ |
| 状态来源，非施加事件 | 是 | 5（buff） | 5 | 5/5/5/-5 | 5/5/5/-5 | ✓ |
| 状态来源 0 层（只能构造） | 仅构造 | 0（buff） | 0 | 0/0/1/0 | 0/0/0/0 | ✓ |
| 道具来源 + 施加事件 | 是 | 3（delta） | 3 | 3/3/3/-3 | 3/3/3/-3 | ✓ |
| 道具来源 + 施加事件缺增量（只能构造） | 仅构造 | 1（delta_missing） | 1 | 1/1/1/-1 | 1/1/1/-1 | ✓ |
| 道具来源 + 施加事件增量 0（只能构造） | 仅构造 | 1（delta_nonpositive） | 1 | 1/1/1/-1 | 1/1/1/-1 | ✓ |
| 道具来源 + 施加事件增量负（只能构造） | 仅构造 | 1（delta_nonpositive） | 1 | 1/1/1/-1 | 1/1/1/-1 | ✓ |
| 道具来源 + 非施加事件带增量 | 是 | 1（default） | 1 | 1/1/1/-1 | 1/1/1/-1 | ✓ |
| 道具来源 + 受伤事件 | 是 | 1（default） | 1 | 1/1/1/-1 | 1/1/1/-1 | ✓ |
| 道具来源，无事件（缺省） | 是 | 1（default） | 1 | 1/1/1/-1 | 1/1/1/-1 | ✓ |

## 实战组合（固定种子 5）

- ✓ buff_rule：每下应 5，实得 { "uid:16": [], "buff:mod436_aura": [5, 5, 5] }
- ✓ delta_rule：每下应 3，实得 { "uid:17": [], "uid:18": [3, 3, 3] }
- ✓ buff_hears_event：每下应 5，实得 { "uid:19": [], "uid:20": [], "buff:mod436_aura": [5, 5, 5] }
- ✓ plain：每下应 1，实得 { "uid:21": [1, 1, 1] }

## 真实反应（不改配方）

- ✓ fire_bleed（已有 bleed 4 + 新来 scorch 6）：[{ "n": 4, "n_want": 4, "damage": [], "damage_want": [], "applied": [{ "buff": "scorched_blood", "delta": 4 }, { "buff": "scorch", "delta": 2 }], "applied_want": [{ "buff": "scorched_blood", "delta": 4 }, { "buff": "scorch", "delta": 2 }], "ok": true }]；同场普通规则 [1, 1]
- ✓ fire_poison（已有 poison 6 + 新来 scorch 2）：[{ "n": 2, "n_want": 2, "damage": [{ "type": "fire", "raw": 60000 }], "damage_want": [{ "type": "fire", "raw": 60000 }], "applied": [{ "buff": "scorch", "delta": 1 }], "applied_want": [{ "buff": "scorch", "delta": 1 }], "ok": true }]；同场普通规则 [1, 1]
- ✓ ice_bleed（已有 bleed 3 + 新来 chill 5）：[{ "n": 3, "n_want": 3, "damage": [], "damage_want": [], "applied": [{ "buff": "chill", "delta": 2 }], "applied_want": [{ "buff": "chill", "delta": 2 }], "ok": true }]；同场普通规则 [1, 1]
- ✓ ice_poison（已有 poison 3 + 新来 chill 5）：[{ "n": 3, "n_want": 3, "damage": [], "damage_want": [], "applied": [{ "buff": "chill", "delta": 2 }], "applied_want": [{ "buff": "chill", "delta": 2 }], "ok": true }]；同场普通规则 [1, 1]
- ✓ poison_bleed（已有 bleed 3 + 新来 poison 5）：[{ "n": 3, "n_want": 3, "damage": [], "damage_want": [], "applied": [{ "buff": "fungal_blood", "delta": 3 }, { "buff": "poison", "delta": 2 }], "applied_want": [{ "buff": "fungal_blood", "delta": 3 }, { "buff": "poison", "delta": 2 }], "ok": true }]；同场普通规则 [1, 1]
- ✓ lightning_poison（已有 poison 3 + 新来 numb 5）：[{ "n": 3, "n_want": 3, "damage": [], "damage_want": [], "applied": [{ "buff": "virulent", "delta": 3 }, { "buff": "numb", "delta": 2 }], "applied_want": [{ "buff": "virulent", "delta": 3 }, { "buff": "numb", "delta": 2 }], "ok": true }]；同场普通规则 [1, 1]

不符 0 项
