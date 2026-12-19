## MOD-401 属性表：引用 → 识别 → 显示名 → 页面位置

### zh

名字回调 63 次（期望 63）、说明回调 21 次，次序对上：是；每格对上：是；分隔符对：是；共 88 格。同名不同引用：{}

| 行 | 行名（来源） | 名字格 | 一侧 | 引用 | 类 | 源头有 | 源头名 | 显示名 | 省略 | 错误替换 | 所在格 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 生命（stat） | 4 | 正 | `+max_hp` | axis_pos | 是 | 生长 | 生长 |  |  | 6 |
| 0 | 生命（stat） | 4 | 负 | `-max_hp` | axis_neg | 是 | 衰颓 | 衰颓 |  |  | 7 |
| 1 | 生命回复（stat） | 8 | 正 | `+regen_hp` | axis_pos | 是 | 回春 | 回春 |  |  | 10 |
| 1 | 生命回复（stat） | 8 | 正 | `+regen_hp_pct` | axis_pos | 是 | 再生 | 再生 |  |  | 10 |
| 1 | 生命回复（stat） | 8 | 负 | `-regen_hp` | axis_neg | 是 | 失血 | 失血 |  |  | 11 |
| 1 | 生命回复（stat） | 8 | 负 | `-regen_hp_pct` | axis_neg | 是 | 腐蚀 | 腐蚀 |  |  | 11 |
| 2 | 护甲（stat） | 12 | — | — | — | — | — | — | — | — | 14/15（—） |
| 3 | 格挡（stat） | 16 | 正 | `+block` | axis_pos | 是 | 加固 | 加固 |  |  | 18 |
| 3 | 格挡（stat） | 16 | 负 | `-block` | axis_neg | 是 | 破绽 | 破绽 |  |  | 19 |
| 4 | 庇护（stat） | 20 | — | — | — | — | — | — | — | — | 22/23（—） |
| 5 | 耐力上限（stat） | 24 | 负 | `term:超重` | term | 是 | 超重 | 超重 |  |  | 27 |
| 6 | 耐力回复（stat） | 28 | 正 | `+regen_stamina` | axis_pos | 是 | 耐力回复 | 耐力回复 |  |  | 30 |
| 6 | 耐力回复（stat） | 28 | 负 | `-regen_stamina` | axis_neg | 是 | 疲乏 | 疲乏 |  |  | 31 |
| 6 | 耐力回复（stat） | 28 | 负 | `term:吃力` | term | 是 | 吃力 | 吃力 |  |  | 31 |
| 6 | 耐力回复（stat） | 28 | 负 | `term:超重` | term | 是 | 超重 | 超重 |  |  | 31 |
| 7 | 耐力消耗（stat） | 32 | 正 | `+stamina_cost` | axis_pos | 是 | 灵巧 | 灵巧 |  |  | 34 |
| 7 | 耐力消耗（stat） | 32 | 负 | `-stamina_cost` | axis_neg | 是 | 笨拙 | 笨拙 |  |  | 35 |
| 7 | 耐力消耗（stat） | 32 | 负 | `buff:numb` | buff | 是 | 麻痹 | 麻痹 |  |  | 35 |
| 8 | 急速（stat） | 36 | 正 | `+attack_speed` | axis_pos | 是 | 加速 | 加速 |  |  | 38 |
| 8 | 急速（stat） | 36 | 负 | `-attack_speed` | axis_neg | 是 | 减速 | 减速 |  |  | 39 |
| 8 | 急速（stat） | 36 | 负 | `term:吃力` | term | 是 | 吃力 | 吃力 |  |  | 39 |
| 8 | 急速（stat） | 36 | 负 | `term:超重` | term | 是 | 超重 | 超重 |  |  | 39 |
| 9 | 冷却（stat） | 40 | 负 | `buff:chill` | buff | 是 | 寒冷 | 寒冷 |  |  | 43 |
| 10 | 伤害（stat） | 44 | 正 | `+damage_dealt` | axis_pos | 是 | 强攻 | 强攻 |  |  | 46 |
| 10 | 伤害（stat） | 44 | 负 | `-damage_dealt` | axis_neg | 是 | 虚弱 | 虚弱 |  |  | 47 |
| 11 | 受到的伤害（name） | 48 | 正 | `-damage_taken` | axis_neg | 是 | 坚韧 | 坚韧 |  |  | 50 |
| 11 | 受到的伤害（name） | 48 | 负 | `+damage_taken` | axis_pos | 是 | 易伤 | 易伤 |  |  | 51 |
| 11 | 受到的伤害（name） | 48 | 负 | `buff:virulent` | buff | 是 | 剧毒 | 剧毒 |  |  | 51 |
| 12 | 暴击率（stat） | 52 | 正 | `+crit_chance` | axis_pos | 是 | 锐目 | 锐目 |  |  | 54 |
| 12 | 暴击率（stat） | 52 | 负 | `-crit_chance` | axis_neg | 是 | 失准 | 失准 |  |  | 55 |
| 13 | 暴击伤害（stat） | 56 | 正 | `+crit_damage` | axis_pos | 是 | 致命 | 致命 |  |  | 58 |
| 13 | 暴击伤害（stat） | 56 | 负 | `-crit_damage` | axis_neg | 是 | 钝击 | 钝击 |  |  | 59 |
| 14 | 物理伤害（dtype） | 60 | 正 | `+physical_damage` | axis_pos | 是 | 锋锐 | 锋锐 |  |  | 62 |
| 14 | 物理伤害（dtype） | 60 | 负 | `-physical_damage` | axis_neg | 是 | 卷刃 | 卷刃 |  |  | 63 |
| 15 | 火焰伤害（dtype） | 64 | 正 | `+fire_damage` | axis_pos | 是 | 炽烈 | 炽烈 |  |  | 66 |
| 15 | 火焰伤害（dtype） | 64 | 负 | `-fire_damage` | axis_neg | 是 | 熄火 | 熄火 |  |  | 67 |
| 16 | 冰霜伤害（dtype） | 68 | 正 | `+ice_damage` | axis_pos | 是 | 凛冽 | 凛冽 |  |  | 70 |
| 16 | 冰霜伤害（dtype） | 68 | 负 | `-ice_damage` | axis_neg | 是 | 回暖 | 回暖 |  |  | 71 |
| 17 | 雷电伤害（dtype） | 72 | 正 | `+lightning_damage` | axis_pos | 是 | 雷鸣 | 雷鸣 |  |  | 74 |
| 17 | 雷电伤害（dtype） | 72 | 负 | `-lightning_damage` | axis_neg | 是 | 绝缘 | 绝缘 |  |  | 75 |
| 18 | 毒素伤害（dtype） | 76 | 正 | `+poison_damage` | axis_pos | 是 | 烈毒 | 烈毒 |  |  | 78 |
| 18 | 毒素伤害（dtype） | 76 | 负 | `-poison_damage` | axis_neg | 是 | 稀释 | 稀释 |  |  | 79 |
| 19 | 法力上限（stat） | 80 | 正 | `+max_mana` | axis_pos | 是 | 充盈 | 充盈 |  |  | 82 |
| 19 | 法力上限（stat） | 80 | 负 | `-max_mana` | axis_neg | 是 | 枯竭 | 枯竭 |  |  | 83 |
| 20 | 法力回复（stat） | 84 | — | — | — | — | — | — | — | — | 86/87（—） |

### en

名字回调 63 次（期望 63）、说明回调 21 次，次序对上：是；每格对上：是；分隔符对：是；共 88 格。同名不同引用：{}

| 行 | 行名（来源） | 名字格 | 一侧 | 引用 | 类 | 源头有 | 源头名 | 显示名 | 省略 | 错误替换 | 所在格 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | Health（stat） | 4 | 正 | `+max_hp` | axis_pos | 是 | Vigor | Vigor |  |  | 6 |
| 0 | Health（stat） | 4 | 负 | `-max_hp` | axis_neg | 是 | Decline | Decline |  |  | 7 |
| 1 | Health regen（stat） | 8 | 正 | `+regen_hp` | axis_pos | 是 | Renewal | Renewal |  |  | 10 |
| 1 | Health regen（stat） | 8 | 正 | `+regen_hp_pct` | axis_pos | 是 | Regeneration | Regeneration |  |  | 10 |
| 1 | Health regen（stat） | 8 | 负 | `-regen_hp` | axis_neg | 是 | Bleeding Out | Bleeding Out |  |  | 11 |
| 1 | Health regen（stat） | 8 | 负 | `-regen_hp_pct` | axis_neg | 是 | Corrosion | Corrosion |  |  | 11 |
| 2 | Armor（stat） | 12 | — | — | — | — | — | — | — | — | 14/15（—） |
| 3 | Block（stat） | 16 | 正 | `+block` | axis_pos | 是 | Fortified | Fortified |  |  | 18 |
| 3 | Block（stat） | 16 | 负 | `-block` | axis_neg | 是 | Exposed | Exposed |  |  | 19 |
| 4 | Aegis（stat） | 20 | — | — | — | — | — | — | — | — | 22/23（—） |
| 5 | Max stamina（stat） | 24 | 负 | `term:超重` | term | 是 | Overloaded | Overloaded |  |  | 27 |
| 6 | Stamina regen（stat） | 28 | 正 | `+regen_stamina` | axis_pos | 是 | Second Wind | Second Wind |  |  | 30 |
| 6 | Stamina regen（stat） | 28 | 负 | `-regen_stamina` | axis_neg | 是 | Fatigue | Fatigue |  |  | 31 |
| 6 | Stamina regen（stat） | 28 | 负 | `term:吃力` | term | 是 | Burdened | Burdened |  |  | 31 |
| 6 | Stamina regen（stat） | 28 | 负 | `term:超重` | term | 是 | Overloaded | Overloaded |  |  | 31 |
| 7 | Stamina cost（stat） | 32 | 正 | `+stamina_cost` | axis_pos | 是 | Nimble | Nimble |  |  | 34 |
| 7 | Stamina cost（stat） | 32 | 负 | `-stamina_cost` | axis_neg | 是 | Clumsy | Clumsy |  |  | 35 |
| 7 | Stamina cost（stat） | 32 | 负 | `buff:numb` | buff | 是 | Paralysis | Paralysis |  |  | 35 |
| 8 | Haste（stat） | 36 | 正 | `+attack_speed` | axis_pos | 是 | Haste | Haste |  |  | 38 |
| 8 | Haste（stat） | 36 | 负 | `-attack_speed` | axis_neg | 是 | Slow | Slow |  |  | 39 |
| 8 | Haste（stat） | 36 | 负 | `term:吃力` | term | 是 | Burdened | Burdened |  |  | 39 |
| 8 | Haste（stat） | 36 | 负 | `term:超重` | term | 是 | Overloaded | Overloaded |  |  | 39 |
| 9 | Cooldown（stat） | 40 | 负 | `buff:chill` | buff | 是 | Chill | Chill |  |  | 43 |
| 10 | Damage（stat） | 44 | 正 | `+damage_dealt` | axis_pos | 是 | Might | Might |  |  | 46 |
| 10 | Damage（stat） | 44 | 负 | `-damage_dealt` | axis_neg | 是 | Weak | Weak |  |  | 47 |
| 11 | Damage taken（name） | 48 | 正 | `-damage_taken` | axis_neg | 是 | Hardy | Hardy |  |  | 50 |
| 11 | Damage taken（name） | 48 | 负 | `+damage_taken` | axis_pos | 是 | Vulnerable | Vulnerable |  |  | 51 |
| 11 | Damage taken（name） | 48 | 负 | `buff:virulent` | buff | 是 | Virulent Poison | Virulent Poison |  |  | 51 |
| 12 | Crit chance（stat） | 52 | 正 | `+crit_chance` | axis_pos | 是 | Keen Eye | Keen Eye |  |  | 54 |
| 12 | Crit chance（stat） | 52 | 负 | `-crit_chance` | axis_neg | 是 | Off Target | Off Target |  |  | 55 |
| 13 | Crit damage（stat） | 56 | 正 | `+crit_damage` | axis_pos | 是 | Lethal | Lethal |  |  | 58 |
| 13 | Crit damage（stat） | 56 | 负 | `-crit_damage` | axis_neg | 是 | Blunted | Blunted |  |  | 59 |
| 14 | Physical damage（dtype） | 60 | 正 | `+physical_damage` | axis_pos | 是 | Honed | Honed |  |  | 62 |
| 14 | Physical damage（dtype） | 60 | 负 | `-physical_damage` | axis_neg | 是 | Dulled | Dulled |  |  | 63 |
| 15 | Fire damage（dtype） | 64 | 正 | `+fire_damage` | axis_pos | 是 | Blaze | Blaze |  |  | 66 |
| 15 | Fire damage（dtype） | 64 | 负 | `-fire_damage` | axis_neg | 是 | Doused | Doused |  |  | 67 |
| 16 | Ice damage（dtype） | 68 | 正 | `+ice_damage` | axis_pos | 是 | Bitter Cold | Bitter Cold |  |  | 70 |
| 16 | Ice damage（dtype） | 68 | 负 | `-ice_damage` | axis_neg | 是 | Thaw | Thaw |  |  | 71 |
| 17 | Lightning damage（dtype） | 72 | 正 | `+lightning_damage` | axis_pos | 是 | Thunder | Thunder |  |  | 74 |
| 17 | Lightning damage（dtype） | 72 | 负 | `-lightning_damage` | axis_neg | 是 | Grounded | Grounded |  |  | 75 |
| 18 | Toxin damage（dtype） | 76 | 正 | `+poison_damage` | axis_pos | 是 | Venom | Venom |  |  | 78 |
| 18 | Toxin damage（dtype） | 76 | 负 | `-poison_damage` | axis_neg | 是 | Diluted | Diluted |  |  | 79 |
| 19 | Max mana（stat） | 80 | 正 | `+max_mana` | axis_pos | 是 | Brimming | Brimming |  |  | 82 |
| 19 | Max mana（stat） | 80 | 负 | `-max_mana` | axis_neg | 是 | Drained | Drained |  |  | 83 |
| 20 | Mana regen（stat） | 84 | — | — | — | — | — | — | — | — | 86/87（—） |

英文页里名字 / 状态格还带中文的行：无

