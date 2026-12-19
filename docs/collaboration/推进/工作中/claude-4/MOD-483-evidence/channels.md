# MOD-483 混合增益列表在局内、掉落和战斗的实际贡献（工具 tools/mod_483_buff_channels.gd 生成）

实装通用增益取自 data/run_buffs（guard_mainspring、card_weapon_damage、tech_hauling_1、marked、weakened，避开信仰卡）；实装增益里没有掉落效果，另拼一个通用定义 mod483_mixed（额外抽取 +2、稀有度 3 偏好 +10、负重 +2、加算伤害 +3）。
子项写作「槽.来源#子项序:类」。局内 / 掉落合计写作「字段 前→后」；有初值的掉落上下文 = 抽取 2、幸运 4、稀有度 3 偏好 5。

## 混合效果

| 项 | 内容 |
|---|---|
| 列表 | mod483_mixed / guard_mainspring / card_weapon_damage / tech_hauling_1 |
| 局内子项 | 0.mod483_mixed#1:carry_capacity_bonus 2.card_weapon_damage#0:tag_mods 3.tech_hauling_1#0:carry_capacity_bonus |
| 局内单项增量 | mod483_mixed:carry_capacity_bonus carry_capacity_bonus 0→2 / card_weapon_damage:tag_mods scoped []→[1 项] / tech_hauling_1:carry_capacity_bonus carry_capacity_mult 0→15 |
| 局内合计（原 context） | carry_capacity_mult 0→15；scoped []→[1 项]；carry_capacity_bonus 0→2 |
| 掉落子项 | 0.mod483_mixed#0:extra_rolls 0.mod483_mixed#2:rarity_bias |
| 掉落（新建上下文） | rolls 1→3；rarity_bias {  }→{ 3: 10 } |
| 掉落（有初值，施一次 / 同一上下文施两次） | rolls 2→4；rarity_bias { 3: 5 }→{ 3: 15 } / rolls 2→6；rarity_bias { 3: 5 }→{ 3: 25 } |
| 两路都不收的效果 | — |
| 战斗属性（原 combat_mods，顺序 = 分列） | 0.mod483_mixed#0 |
| 规则（原 combat_rules，顺序 = 分列） | 1.guard_mainspring#0 |
| 标签 | guard_mainspring:guard_reinforce |
| 改返回数组后重读 | 定义未被改动；返回的战斗属性与定义里是同一对象 |
| 对照 | 一致 |

## 仅标签

| 项 | 内容 |
|---|---|
| 列表 | marked |
| 局内子项 | — |
| 局内单项增量 |  |
| 局内合计（原 context） | — |
| 掉落子项 | — |
| 掉落（新建上下文） | — |
| 掉落（有初值，施一次 / 同一上下文施两次） | — / — |
| 两路都不收的效果 | — |
| 战斗属性（原 combat_mods，顺序 = 分列） | — |
| 规则（原 combat_rules，顺序 = 分列） | — |
| 标签 | marked:marked |
| 改返回数组后重读 | 定义未被改动；返回的战斗属性与定义里不是（无属性）同一对象 |
| 对照 | 一致 |

## 空定义槽

| 项 | 内容 |
|---|---|
| 列表 | 空 / tech_hauling_1 / 非定义（stat_modifier） / 无名定义 / weakened |
| 局内子项 | 1.tech_hauling_1#0:carry_capacity_bonus |
| 局内单项增量 | tech_hauling_1:carry_capacity_bonus carry_capacity_mult 0→15 |
| 局内合计（原 context） | carry_capacity_mult 0→15 |
| 掉落子项 | — |
| 掉落（新建上下文） | — |
| 掉落（有初值，施一次 / 同一上下文施两次） | — / — |
| 两路都不收的效果 | — |
| 战斗属性（原 combat_mods，顺序 = 分列） | 4.weakened#0 |
| 规则（原 combat_rules，顺序 = 分列） | — |
| 标签 | — |
| 改返回数组后重读 | 定义未被改动；返回的战斗属性与定义里是同一对象 |
| 对照 | 一致 |

## 重复定义

| 项 | 内容 |
|---|---|
| 列表 | tech_hauling_1 / tech_hauling_1 / mod483_mixed / mod483_mixed |
| 局内子项 | 0.tech_hauling_1#0:carry_capacity_bonus 1.tech_hauling_1#0:carry_capacity_bonus 2.mod483_mixed#1:carry_capacity_bonus 3.mod483_mixed#1:carry_capacity_bonus |
| 局内单项增量 | tech_hauling_1:carry_capacity_bonus carry_capacity_mult 0→15 / tech_hauling_1:carry_capacity_bonus carry_capacity_mult 0→15 / mod483_mixed:carry_capacity_bonus carry_capacity_bonus 0→2 / mod483_mixed:carry_capacity_bonus carry_capacity_bonus 0→2 |
| 局内合计（原 context） | carry_capacity_mult 0→30；carry_capacity_bonus 0→4 |
| 掉落子项 | 2.mod483_mixed#0:extra_rolls 2.mod483_mixed#2:rarity_bias 3.mod483_mixed#0:extra_rolls 3.mod483_mixed#2:rarity_bias |
| 掉落（新建上下文） | rolls 1→5；rarity_bias {  }→{ 3: 20 } |
| 掉落（有初值，施一次 / 同一上下文施两次） | rolls 2→6；rarity_bias { 3: 5 }→{ 3: 25 } / rolls 2→10；rarity_bias { 3: 5 }→{ 3: 45 } |
| 两路都不收的效果 | — |
| 战斗属性（原 combat_mods，顺序 = 分列） | 2.mod483_mixed#0 3.mod483_mixed#0 |
| 规则（原 combat_rules，顺序 = 分列） | — |
| 标签 | — |
| 改返回数组后重读 | 定义未被改动；返回的战斗属性与定义里是同一对象 |
| 对照 | 一致 |

## 反向排列

| 项 | 内容 |
|---|---|
| 列表 | tech_hauling_1 / card_weapon_damage / guard_mainspring / mod483_mixed |
| 局内子项 | 0.tech_hauling_1#0:carry_capacity_bonus 1.card_weapon_damage#0:tag_mods 3.mod483_mixed#1:carry_capacity_bonus |
| 局内单项增量 | tech_hauling_1:carry_capacity_bonus carry_capacity_mult 0→15 / card_weapon_damage:tag_mods scoped []→[1 项] / mod483_mixed:carry_capacity_bonus carry_capacity_bonus 0→2 |
| 局内合计（原 context） | carry_capacity_mult 0→15；scoped []→[1 项]；carry_capacity_bonus 0→2 |
| 掉落子项 | 3.mod483_mixed#0:extra_rolls 3.mod483_mixed#2:rarity_bias |
| 掉落（新建上下文） | rolls 1→3；rarity_bias {  }→{ 3: 10 } |
| 掉落（有初值，施一次 / 同一上下文施两次） | rolls 2→4；rarity_bias { 3: 5 }→{ 3: 15 } / rolls 2→6；rarity_bias { 3: 5 }→{ 3: 25 } |
| 两路都不收的效果 | — |
| 战斗属性（原 combat_mods，顺序 = 分列） | 3.mod483_mixed#0 |
| 规则（原 combat_rules，顺序 = 分列） | 2.guard_mainspring#0 |
| 标签 | guard_mainspring:guard_reinforce |
| 改返回数组后重读 | 定义未被改动；返回的战斗属性与定义里是同一对象 |
| 对照 | 一致 |

两轮重放逐字一致（去掉对象编号）：是。

观察（不改宿主，交主 Codex）：
- 局内与掉落都不是幂等的：同一上下文再施一次就再累加一次（掉落有初值时 2 → 4 → 6）；重复定义各算一次。
- combat_mods / combat_rules 返回新数组，改数组不改到定义；但元素与定义是同一对象，改元素本身会改到定义。
- 列表里的空槽、非定义资源、无名空定义都静默跳过。

不一致 0 组。
