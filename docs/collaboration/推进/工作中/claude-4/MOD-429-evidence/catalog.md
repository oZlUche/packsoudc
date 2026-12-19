# MOD-429 伤害类型的内置回退与内容覆盖

## 正式表（原入口逐 ID）

| id | 来源 | family_of | 性质 | 中文名 | 英文名 | 吃护甲 | 招致反应 | 真实 | 中文说明 | 伤害包现查同一份 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| bleed | content | physical | 真实 · 物理 | 流血 | Bleed | 否 | 否 | 是 | 有 | 是 |
| drain | content | drain | — | 流失 | Drain | 否 | 否 | 否 | 有 | 是 |
| fire | content | fire | — | 火焰 | Fire | 是 | 是 | 否 | 有 | 是 |
| ice | content | ice | — | 冰霜 | Ice | 是 | 是 | 否 | 有 | 是 |
| lightning | content | lightning | — | 雷电 | Lightning | 是 | 是 | 否 | 有 | 是 |
| physical | content | physical | — | 物理 | Physical | 是 | 是 | 否 | 有 | 是 |
| poison | content | poison | — | 毒素 | Toxin | 否 | 否 | 否 | 有 | 是 |
| reflect | content | reflect | — | 反伤 | Reflect | 是 | 否 | 否 | 有 | 是 |

## 实际查表 vs 独立资源清单（忽略缓存重装）

| id | 内置有 | 内容有 | 实际与清单不同的字段 | 内容与内置不同的字段 |
| --- | --- | --- | --- | --- |
| bleed | 是 | 是 | — | en、desc_zh、desc_en |
| drain | 是 | 是 | — | en、desc_zh、desc_en |
| fire | 是 | 是 | — | en、desc_zh、desc_en |
| ice | 是 | 是 | — | en、desc_zh、desc_en |
| lightning | 是 | 是 | — | en、desc_zh、desc_en |
| physical | 是 | 是 | — | en、desc_zh、desc_en |
| poison | 是 | 是 | — | en、desc_zh、desc_en |
| reflect | 是 | 是 | — | en、desc_zh、desc_en |

## 仅内置（不装内容）

| id | 来源 | family_of | 性质 | 中文名 | 英文名 | 吃护甲 | 招致反应 | 真实 | 中文说明 | 伤害包现查同一份 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fire | builtin | fire | — | 火焰 | 火焰 | 是 | 是 | 否 | 空 | 是 |
| poison | builtin | poison | — | 毒素 | 毒素 | 否 | 否 | 否 | 空 | 是 |
| bleed | builtin | physical | 真实 · 物理 | 流血 | 流血 | 否 | 否 | 是 | 有 | 是 |

## 同 id 覆盖与仅内容（临时目录两份：fire 不吃护甲、不招致反应、无说明；新类型 mod429_frost 归冰霜）

| id | 来源 | family_of | 性质 | 中文名 | 英文名 | 吃护甲 | 招致反应 | 真实 | 中文说明 | 伤害包现查同一份 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| fire | content | fire | — | 火焰 | Fire | 是 | 是 | 否 | 有 | 是 |
| fire | temp | fire | — | mod429火 | Mod429 fire | 否 | 否 | 否 | 空 | 是 |
| mod429_frost | temp | ice | — | mod429霜 | Mod429 mod429_frost | 是 | 是 | 否 | 空 | 是 |

- 原 load_dir 装了 2 份；原 register 同 id 拒、新 id 收
- 覆盖前取到的 fire 对象：吃护甲 是，是不是当前那份 否；同一伤害包覆盖后 def() 吃护甲 否
- 清单：bleed, drain, fire, ice, lightning, mod429_frost, mod429_reg, physical, poison, reflect

## 重置后再装

- 原 reset_to_builtins 后：mod429_frost 有 否，运行时登记 mod429_reg 有 否，fire 来源 content，共 8 种
- 改内容里 fire 的中文名再重置：同一个对象 是，重置后名字「mod429改」，文件里「火焰」（之后改回）

## 未知键（原入口给共用回退并告警）

| 键 | 登记 | 会告警 | family_of | 名字 | 回退 id | 回退 family_of | 回退吃护甲 / 招致反应 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `mod429_none` | 否 | 是 | `mod429_none` | `mod429_none` | ? | ? | 是 / 是 |
| `Fire` | 否 | 是 | `Fire` | `Fire` | ? | ? | 是 / 是 |
| `` | 否 | 是 | `` | `` | ? | ? | 是 / 是 |

两个不同未知键拿到同一份回退：是。

## 两轮顺序

- 第一轮 bleed, drain, fire, ice, lightning, physical, poison, reflect；重置后第二轮 bleed, drain, fire, ice, lightning, physical, poison, reflect；字母序 是；场景结束原表恢复 是
