# MOD-585 赠物牌候选与可抽集合

自由模式（不讲解）、标准出装、奉自然之神、种子 2, 6。概率照 NatureGifts.roll 现算，预测用 rng_for 同一种子式但不加 gift_n。

## 种子 2 · 开局赠物池

万神院已到：是；万神院选神：成功；faith_open：是；开局信仰 nature；由这里强设：否

- **herb** 可抽 2 件（= NatureGifts.pool：是）：datura_flower（2）、dried_herbs（0）
  - 另有 2 件特殊道具（赐福版 *_nature 等）不进随机来源
- **ingredient** 可抽 48 件（= NatureGifts.pool：是）：bear_liver（2）、bear_paw（2）、beast_haunch（0）、beast_ribs（0）、big_pumpkin（0）、bitter_endive（0）、black_bean（0）、boar_belly（0）、cabbage（0）、coarse_wheat_bundle（0）、eel_cut（1）、fat_fowl（1）、fat_fowl_leg（1）、fire_gland（2）、fowl_leg（0）、fowl_wing（0）、fragrant_root（0）、frost_gland（2）、game_meat（0）、golden_wheat（1）、honey_jar（1）、honey_pomelo（0）、honeydew（0）、jade_yam（1）、lizard_tail（2）、long_scallion（0）、mane_loin（2）、meat_scrap（0）、mint_bundle（0）、mountain_pear（0）、mountain_yam（0）、prime_beast_leg（1）、prime_game_meat（1）、red_berry_cluster（0）、rice_sack（0）、sour_wheat（0）、spider_leg_meat（2）、toad_leg（0）、turnip（0）、viper_cut（0）、viper_gall（1）、viper_gland（2）、vulture_breast（2）、whole_fowl（0）、wild_berry（0）、wild_scallion（0）、wolf_heart（2）、wolf_shank（0）
  - 另有 48 件特殊道具（赐福版 *_nature 等）不进随机来源
- **seed** 可抽 3 件（= NatureGifts.pool：是）：ironwood_sapling（2）、moonherb_seed（3）、thorn_seed（1）
- **nature**（收获、采摘、交谈用）可抽 108 件；排除按原因：{"不进随机来源（只合成 / 唯一 / 劣化 / 券）":9,"搜索排除（treasure）":7,"特殊道具（封存 / 随身 / 赐福 / 铸牌 / 专属 / 委托）":133}

## 种子 2 · 开局各赠物牌

| 牌 | 类别 | 资格 | 不出的原因 | 池 | 结论 | 落到各档概率（0..4） | 下一件预测（即时牌） | 什么时候给 | 另有作用 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 药材感知 herb_sense | 即时赠物 | 有 | — | 2 | 可发 | 0.850 / 0.000 / 0.150 / 0.000 / 0.000 | dried_herbs | 拿牌当场给一件 | 以后再拿这张：第 r 档权重 ×（1 + gain × 之前拿过几张）^ r |
| 食材感知 food_sense | 即时赠物 | 有 | — | 48 | 可发 | 0.500 / 0.350 / 0.150 / 0.000 / 0.000 | honey_pomelo | 拿牌当场给一件 | 以后再拿这张：第 r 档权重 ×（1 + gain × 之前拿过几张）^ r |
| 培育 sow | 即时赠物 | 有 | — | 3 | 可发 | 0.000 / 0.700 / 0.200 / 0.100 / 0.000 | thorn_seed | 拿牌当场给一件（只在有东西的几档里按比例分） | — |
| 收获 harvest | 以后触发 | 有 | — | 108 | 可发 | 0.495 / 0.347 / 0.099 / 0.050 / 0.010 | — | 战后按新生层数给 | — |
| 初种 seed | 以后触发 | 有 | — | 108 | 可发（按档） | — | — | 攒点进阶后采摘 / 硕果给指定档（按档取，不按权重） | 占质变位，阶段牌另行出 |
| 动物交谈 talk | 以后触发 | 有 | — | 108 | 可发 | 0.495 / 0.347 / 0.099 / 0.050 / 0.010 | — | 遇到野兽（首领除外）战前多一个「交谈」，不打改给一件 | — |
| 育种 breed | 不给道具 | 无 | 背包里没有 seed | 3 | — | — | — | — | 背包里种子每走一步多长几步（要背包里有种子才出） |

牌面完整文字：
- 药材感知：获得一个随机药材，下次通过此牌获得的药材稀有度可能更高
- 食材感知：获得一个随机食材，下次通过此牌获得的食材稀有度可能更高
- 培育：获得一颗随机种子
- 收获：战斗结束时，你每有 40 层新生，地上随机掉落一个自然系道具
- 初种：累积获得 100 点新生后进化（可以跨多场战斗累积，战斗结算后进化）
- 动物交谈：遭遇野兽时可以不战斗，改为获得一件随机自然系道具
- 育种：背包内的种子道具生长速度翻倍

## 种子 2 · 自然出现（真实 offer，有赠物牌挑赠物牌，否则第一张）

| 步 | 方式 | 等级 | 摆的牌 | 选 | 资格 | 池 | 结论 | 预测 | 实际赠物（uid 名 档 落点） | 赠物计数 | 地面 | 背包 | 选牌签 | 结果 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 自然出现 | 1 | seed、bounty、wane | seed | 有 | 108 | 可发（按档） | — | 无 | +0 | +0 | +0 | +0 | 正常未触发 |
| 2 | 自然出现 | 2 | card_hp_pct、card_stamina_flat、sow | sow | 有 | 3 | 可发 | thorn_seed | 7 thorn_seed 1 地上 | +1 | +1 | +0 | +0 | 给了 |
| 3 | 自然出现 | 3 | card_rest、food_sense、card_next_search | food_sense | 有 | 48 | 可发 | mint_bundle | 8 mint_bundle 0 地上 | +1 | +1 | +0 | +0 | 给了 |
| 4 | 自然出现 | 4 | herb、talk、poison | talk | 有 | 108 | 可发 | — | 无 | +0 | +0 | +0 | +0 | 正常未触发 |
| 5 | 自然出现 | 5 | card_crit_damage、card_crit_chance、food | card_crit_damage | — | — | — | — | 无 | +0 | +0 | +0 | +0 | 非赠物牌 |

## 种子 6 · 开局赠物池

万神院已到：是；万神院选神：成功；faith_open：是；开局信仰 nature；由这里强设：否

- **herb** 可抽 2 件（= NatureGifts.pool：是）：datura_flower（2）、dried_herbs（0）
  - 另有 2 件特殊道具（赐福版 *_nature 等）不进随机来源
- **ingredient** 可抽 48 件（= NatureGifts.pool：是）：bear_liver（2）、bear_paw（2）、beast_haunch（0）、beast_ribs（0）、big_pumpkin（0）、bitter_endive（0）、black_bean（0）、boar_belly（0）、cabbage（0）、coarse_wheat_bundle（0）、eel_cut（1）、fat_fowl（1）、fat_fowl_leg（1）、fire_gland（2）、fowl_leg（0）、fowl_wing（0）、fragrant_root（0）、frost_gland（2）、game_meat（0）、golden_wheat（1）、honey_jar（1）、honey_pomelo（0）、honeydew（0）、jade_yam（1）、lizard_tail（2）、long_scallion（0）、mane_loin（2）、meat_scrap（0）、mint_bundle（0）、mountain_pear（0）、mountain_yam（0）、prime_beast_leg（1）、prime_game_meat（1）、red_berry_cluster（0）、rice_sack（0）、sour_wheat（0）、spider_leg_meat（2）、toad_leg（0）、turnip（0）、viper_cut（0）、viper_gall（1）、viper_gland（2）、vulture_breast（2）、whole_fowl（0）、wild_berry（0）、wild_scallion（0）、wolf_heart（2）、wolf_shank（0）
  - 另有 48 件特殊道具（赐福版 *_nature 等）不进随机来源
- **seed** 可抽 3 件（= NatureGifts.pool：是）：ironwood_sapling（2）、moonherb_seed（3）、thorn_seed（1）
- **nature**（收获、采摘、交谈用）可抽 108 件；排除按原因：{"不进随机来源（只合成 / 唯一 / 劣化 / 券）":9,"搜索排除（treasure）":7,"特殊道具（封存 / 随身 / 赐福 / 铸牌 / 专属 / 委托）":133}

## 种子 6 · 开局各赠物牌

| 牌 | 类别 | 资格 | 不出的原因 | 池 | 结论 | 落到各档概率（0..4） | 下一件预测（即时牌） | 什么时候给 | 另有作用 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 药材感知 herb_sense | 即时赠物 | 有 | — | 2 | 可发 | 0.850 / 0.000 / 0.150 / 0.000 / 0.000 | dried_herbs | 拿牌当场给一件 | 以后再拿这张：第 r 档权重 ×（1 + gain × 之前拿过几张）^ r |
| 食材感知 food_sense | 即时赠物 | 有 | — | 48 | 可发 | 0.500 / 0.350 / 0.150 / 0.000 / 0.000 | whole_fowl | 拿牌当场给一件 | 以后再拿这张：第 r 档权重 ×（1 + gain × 之前拿过几张）^ r |
| 培育 sow | 即时赠物 | 有 | — | 3 | 可发 | 0.000 / 0.700 / 0.200 / 0.100 / 0.000 | moonherb_seed | 拿牌当场给一件（只在有东西的几档里按比例分） | — |
| 收获 harvest | 以后触发 | 有 | — | 108 | 可发 | 0.495 / 0.347 / 0.099 / 0.050 / 0.010 | — | 战后按新生层数给 | — |
| 初种 seed | 以后触发 | 有 | — | 108 | 可发（按档） | — | — | 攒点进阶后采摘 / 硕果给指定档（按档取，不按权重） | 占质变位，阶段牌另行出 |
| 动物交谈 talk | 以后触发 | 有 | — | 108 | 可发 | 0.495 / 0.347 / 0.099 / 0.050 / 0.010 | — | 遇到野兽（首领除外）战前多一个「交谈」，不打改给一件 | — |
| 育种 breed | 不给道具 | 无 | 背包里没有 seed | 3 | — | — | — | — | 背包里种子每走一步多长几步（要背包里有种子才出） |

牌面完整文字：
- 药材感知：获得一个随机药材，下次通过此牌获得的药材稀有度可能更高
- 食材感知：获得一个随机食材，下次通过此牌获得的食材稀有度可能更高
- 培育：获得一颗随机种子
- 收获：战斗结束时，你每有 40 层新生，地上随机掉落一个自然系道具
- 初种：累积获得 100 点新生后进化（可以跨多场战斗累积，战斗结算后进化）
- 动物交谈：遭遇野兽时可以不战斗，改为获得一件随机自然系道具
- 育种：背包内的种子道具生长速度翻倍

## 种子 6 · 自然出现（真实 offer，有赠物牌挑赠物牌，否则第一张）

| 步 | 方式 | 等级 | 摆的牌 | 选 | 资格 | 池 | 结论 | 预测 | 实际赠物（uid 名 档 落点） | 赠物计数 | 地面 | 背包 | 选牌签 | 结果 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 自然出现 | 1 | guard、grow、decay | guard | — | — | — | — | 无 | +0 | +0 | +0 | +0 | 非赠物牌 |
| 2 | 自然出现 | 2 | food_sense、card_weapon_damage、card_rest | food_sense | 有 | 48 | 可发 | whole_fowl | 7 whole_fowl 0 地上 | +1 | +1 | +0 | +0 | 给了 |
| 3 | 自然出现 | 3 | food_sense、card_rest、card_stamina_pct | food_sense | 有 | 48 | 可发 | fat_fowl_leg | 8 fat_fowl_leg 1 地上 | +1 | +1 | +0 | +0 | 给了 |
| 4 | 自然出现 | 4 | card_vitality、card_hp_pct、survive | card_vitality | — | — | — | — | 无 | +0 | +0 | +0 | +0 | 非赠物牌 |
| 5 | 自然出现 | 5 | card_stamina_pct、card_hp_pct、herb_sense | herb_sense | 有 | 2 | 可发 | dried_herbs | 9 dried_herbs 0 地上 | +1 | +1 | +0 | +0 | 给了 |

## 种子 2（对照：存档没开信仰，开局后强设自然之神） · 开局赠物池

万神院已到：否；万神院选神：—；faith_open：否；开局信仰 nature；由这里强设：是

- **herb** 可抽 2 件（= NatureGifts.pool：是）：datura_flower（2）、dried_herbs（0）
  - 另有 2 件特殊道具（赐福版 *_nature 等）不进随机来源
- **ingredient** 可抽 48 件（= NatureGifts.pool：是）：bear_liver（2）、bear_paw（2）、beast_haunch（0）、beast_ribs（0）、big_pumpkin（0）、bitter_endive（0）、black_bean（0）、boar_belly（0）、cabbage（0）、coarse_wheat_bundle（0）、eel_cut（1）、fat_fowl（1）、fat_fowl_leg（1）、fire_gland（2）、fowl_leg（0）、fowl_wing（0）、fragrant_root（0）、frost_gland（2）、game_meat（0）、golden_wheat（1）、honey_jar（1）、honey_pomelo（0）、honeydew（0）、jade_yam（1）、lizard_tail（2）、long_scallion（0）、mane_loin（2）、meat_scrap（0）、mint_bundle（0）、mountain_pear（0）、mountain_yam（0）、prime_beast_leg（1）、prime_game_meat（1）、red_berry_cluster（0）、rice_sack（0）、sour_wheat（0）、spider_leg_meat（2）、toad_leg（0）、turnip（0）、viper_cut（0）、viper_gall（1）、viper_gland（2）、vulture_breast（2）、whole_fowl（0）、wild_berry（0）、wild_scallion（0）、wolf_heart（2）、wolf_shank（0）
  - 另有 48 件特殊道具（赐福版 *_nature 等）不进随机来源
- **seed** 可抽 0 件（= NatureGifts.pool：是）：无
  - 排除 ironwood_sapling（2）：锁着（局外未解锁）
  - 排除 moonherb_seed（3）：锁着（局外未解锁）
  - 排除 thorn_seed（1）：锁着（局外未解锁）
- **nature**（收获、采摘、交谈用）可抽 105 件；排除按原因：{"不进随机来源（只合成 / 唯一 / 劣化 / 券）":9,"搜索排除（treasure）":7,"特殊道具（封存 / 随身 / 赐福 / 铸牌 / 专属 / 委托）":133,"锁着（局外未解锁）":3}

## 种子 2（对照） · 开局各赠物牌

（只列和上面不同的）培育：池 0、空池；育种：背包里没有 seed

## 种子 2（对照） · 自然出现（真实 offer，有赠物牌挑赠物牌，否则第一张）

| 步 | 方式 | 等级 | 摆的牌 | 选 | 资格 | 池 | 结论 | 预测 | 实际赠物（uid 名 档 落点） | 赠物计数 | 地面 | 背包 | 选牌签 | 结果 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 自然出现 | 1 | card_weapon_damage、card_crit_chance、card_weapon_haste | card_weapon_damage | — | — | — | — | 无 | +0 | +0 | +0 | +0 | 非赠物牌 |
| 2 | 自然出现 | 2 | card_hp_pct、card_stamina_flat、sow | sow | 有 | 0 | 空池 | — | 无 | +1 | +0 | +0 | +0 | 空池未给 |
| 3 | 自然出现 | 3 | card_rest、food_sense、card_next_search | food_sense | 有 | 48 | 可发 | mint_bundle | 7 mint_bundle 0 地上 | +1 | +1 | +0 | +0 | 给了 |
| 4 | 自然出现 | 4 | herb、talk、poison | talk | 有 | 105 | 可发 | — | 无 | +0 | +0 | +0 | +0 | 正常未触发 |
| 5 | 自然出现 | 5 | card_crit_damage、card_crit_chance、food | card_crit_damage | — | — | — | — | 无 | +0 | +0 | +0 | +0 | 非赠物牌 |

## 种子 2 · 替换候选（欠一次普通选牌时把摆的牌换成这一张，宿主 pick 照走）

| 步 | 方式 | 等级 | 摆的牌 | 选 | 资格 | 池 | 结论 | 预测 | 实际赠物（uid 名 档 落点） | 赠物计数 | 地面 | 背包 | 选牌签 | 结果 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 替换候选 | 2 | herb_sense | herb_sense | 有 | 2 | 可发 | dried_herbs | 7 dried_herbs 0 地上 | +1 | +1 | +0 | +0 | 给了 |
| 2 | 替换候选 | 3 | food_sense | food_sense | 有 | 48 | 可发 | mint_bundle | 8 mint_bundle 0 地上 | +1 | +1 | +0 | +0 | 给了 |
| 3 | 替换候选 | 4 | sow | sow | 有 | 3 | 可发 | thorn_seed | 9 thorn_seed 1 地上 | +1 | +1 | +0 | +0 | 给了 |
| 4 | 替换候选 | 5 | harvest | harvest | 有 | 108 | 可发 | — | 无 | +0 | +0 | +0 | +0 | 正常未触发 |
| 5 | 替换候选 | 6 | seed | seed | 有 | 108 | 可发（按档） | — | 无 | +0 | +0 | +0 | +0 | 正常未触发 |
| 6 | 替换候选 | 7 | talk | talk | 有 | 108 | 可发 | — | 无 | +0 | +0 | +0 | +0 | 正常未触发 |
| 7 | 替换候选 | 8 | breed | breed | 无 | 3 | — | — | 无 | +0 | +0 | +0 | +0 | 不给道具 |

## 人为缺数据（只这一局副本）

A. 道具表副本锁上药材 datura_flower, dried_herbs，再换上药材感知：

| 步 | 方式 | 等级 | 摆的牌 | 选 | 资格 | 池 | 结论 | 预测 | 实际赠物（uid 名 档 落点） | 赠物计数 | 地面 | 背包 | 选牌签 | 结果 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 替换候选 | 2 | herb_sense | herb_sense | 有 | 0 | 空池 | — | 无 | +1 | +0 | +0 | +0 | 空池未给 |

B. 牌表副本：食材感知 w0..w4 全 0（核对：权重不足，总权重 0.0）；药材感知只 w4 = 1（核对：可发（部分够不到），够不到 dried_herbs）：

| 步 | 方式 | 等级 | 摆的牌 | 选 | 资格 | 池 | 结论 | 预测 | 实际赠物（uid 名 档 落点） | 赠物计数 | 地面 | 背包 | 选牌签 | 结果 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 替换候选 | 2 | food_sense | food_sense | 有 | 48 | 权重不足 | bitter_endive | 7 bitter_endive 0 地上 | +1 | +1 | +0 | +0 | 给了 |
| 2 | 替换候选 | 3 | herb_sense | herb_sense | 有 | 2 | 可发（部分够不到） | datura_flower | 8 datura_flower 2 地上 | +1 | +1 | +0 | +0 | 给了 |

## 反复只读

- 开局核三遍前后：draws 1 → 1，gift_n 0 → 0，存档哈希 154820312 → 154820312，相同：是
- 每次选牌前核三遍 vs 不核，五步摆牌、所选、赠物、计数逐条相同：是
