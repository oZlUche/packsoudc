
# MOD-404 献祭规则逐条计值

对照 6244 对（7 位神 × 892 件）；与原不一致 0；逐条与合并取整有差 0；多条命中 163 对

## 规则

| 神 | 标签（任一） | 格数下限 | 体积档 | 显式属性 | 倍率 | 逐格 |
| --- | --- | --- | --- | --- | --- | --- |
| brute | beast_part | 0 | -1 |  | 5.0 |  |
| brute |  | 9 | -1 |  | 10.0 |  |
| brute | weapon | 0 | -1 |  | 2.0 |  |
| earth |  | 9 | -1 |  | 5.0 | 是 |
| hunt | beast_part | 0 | -1 |  | 10.0 |  |
| hunt | food | 0 | -1 |  | 5.0 |  |
| nature | nature | 0 | -1 |  | 5.0 |  |
| nature | food | 0 | -1 |  | 5.0 |  |
| nature | armor,shield | 0 | -1 |  | 5.0 |  |
| skill | weapon | 0 | -1 |  | 5.0 |  |
| skill | armor,shield | 0 | -1 |  | 5.0 |  |
| skill |  | 0 | -1 | crit_chance | 8.0 |  |
| skill | crafted | 0 | -1 |  | 5.0 |  |
| sun | crystal | 0 | -1 |  | 5.0 |  |
| sun | fire | 0 | -1 |  | 5.0 |  |
| sun | valuable | 0 | -1 |  | 5.0 |  |
| sun |  | 0 | 2 |  | 5.0 |  |

## 多条命中（每位神前 6 件）

| 神 | 物品 | 条数 | 各条（命中标签：未取整 → 取整） | 合计 |
| --- | --- | --- | --- | --- |
| brute | bonesteel_greatsword | 2 | （体积 / 属性）：80.0 → 80；weapon：16.0 → 16 | 96 |
| brute | boneiron_club | 2 | （体积 / 属性）：80.0 → 80；weapon：16.0 → 16 | 96 |
| brute | bengshan_lesser | 2 | （体积 / 属性）：320.0 → 320；weapon：64.0 → 64 | 384 |
| brute | bengshan | 2 | （体积 / 属性）：320.0 → 320；weapon：64.0 → 64 | 384 |
| brute | thunder_boneiron_club_sun | 2 | （体积 / 属性）：320.0 → 320；weapon：64.0 → 64 | 384 |
| brute | thunder_boneiron_club_earth | 2 | （体积 / 属性）：320.0 → 320；weapon：64.0 → 64 | 384 |
| nature | candied_fruit | 2 | nature：10.0 → 10；food：10.0 → 10 | 20 |
| nature | leather_armor_sun | 2 | nature：20.0 → 20；armor：20.0 → 20 | 40 |
| nature | leather_armor_nature | 2 | nature：20.0 → 20；armor：20.0 → 20 | 80 |
| nature | leather_armor_earth | 2 | nature：20.0 → 20；armor：20.0 → 20 | 40 |
| nature | leather_armor | 2 | nature：10.0 → 10；armor：10.0 → 10 | 20 |
| nature | vegetable_soup_nature | 2 | nature：10.0 → 10；food：10.0 → 10 | 40 |
| skill | brass_plating | 2 | shield：10.0 → 10；crafted：10.0 → 10 | 20 |
| skill | bonesteel_greatsword | 2 | weapon：40.0 → 40；（体积 / 属性）：64.0 → 64 | 104 |
| skill | bonesteel_broadsword | 2 | weapon：40.0 → 40；（体积 / 属性）：64.0 → 64 | 104 |
| skill | bonefang_dagger | 2 | weapon：20.0 → 20；（体积 / 属性）：32.0 → 32 | 52 |
| skill | bone_greatsword | 2 | weapon：20.0 → 20；（体积 / 属性）：32.0 → 32 | 52 |
| skill | bone_broadsword | 2 | weapon：20.0 → 20；（体积 / 属性）：32.0 → 32 | 52 |
| sun | bronze_ritual_vessel | 2 | valuable：40.0 → 40；（体积 / 属性）：40.0 → 40 | 80 |
| sun | bronze_lamp_stand | 2 | valuable：40.0 → 40；（体积 / 属性）：40.0 → 40 | 80 |
| sun | bronze_censer | 2 | valuable：40.0 → 40；（体积 / 属性）：40.0 → 40 | 80 |
| sun | brocade_tapestry | 2 | valuable：40.0 → 40；（体积 / 属性）：40.0 → 40 | 80 |
| sun | silver_platter_earth | 2 | valuable：80.0 → 80；（体积 / 属性）：80.0 → 80 | 160 |
| sun | painted_jar_earth | 2 | valuable：80.0 → 80；（体积 / 属性）：80.0 → 80 | 160 |

各神多条命中对数：{ "brute": 42, "nature": 30, "skill": 53, "sun": 38 }

## 自造：取整差与显式属性键类型

两条各 0.5（稀有 0）：逐条取整合计 2，先合计再取整 1，原 2
显式属性键写成字符串 "crit_chance"：原判 true；写成 StringName &"crit_chance"：原判 true
