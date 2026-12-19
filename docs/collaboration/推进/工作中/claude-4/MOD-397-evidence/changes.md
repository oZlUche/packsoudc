
# MOD-397 内容快照差异明细

## 仓内冻结快照（tests/fixtures/content_snapshot.json）对现内容

冻结 794 件，现表 892 件；两边报的一样：是；原检查 0 条

| 分类 | 件数 |
| --- | --- |
| added | 98 |
| kept | 794 |

未落到现物：[]

## 非「不变」、非新增的件

| id | 分类 | 登记 | 落地 | 变化 | 备注 |
| --- | --- | --- | --- | --- | --- |

新增（冻结快照里没有，98 件；以后改它们的形状原检查不会报）：ale, amethyst_geode, amethyst_geode_nature, blood_ruby, blood_ruby_nature, brass_compass, brocade_tapestry, brocade_tapestry_earth, bronze_censer, bronze_censer_earth, bronze_lamp_stand, bronze_lamp_stand_earth, bronze_mirror, bronze_official_seal, bronze_ritual_vessel, bronze_ritual_vessel_earth, candied_fruit, candied_fruit_nature, dried_fruit, dried_fruit_nature, emerald, emerald_nature, fruit_wine, gilded_bust, gilded_palace_lamp, gilded_palace_lamp_earth, gilded_phiale, gilded_relief, gilded_relief_earth, gilded_ring, gold_torque, golden_chariot, golden_chariot_earth, golden_cicada, golden_colossus, golden_colossus_earth, golden_horn, golden_horse, golden_laurel, golden_laurel_earth, golden_peacock, golden_peacock_earth, golden_serpent, imperial_scepter, imperial_seal, inlaid_slab, insect_amber, insect_amber_nature, ivory_carving, ivory_casket, ivory_chessboard, ivory_chessboard_earth, jade_branch, jade_cicada, jade_lattice, jade_lattice_earth, jade_ring_disc, jeweled_crown, lacquer_box, legion_silver_banner, legion_silver_banner_earth, lone_king_pack, malachite_mosaic, malachite_mosaic_earth, marble_head, mead, meat_stew, meat_stew_nature, painted_jar, painted_jar_earth, pearl_pendant, pearl_pendant_nature, pearl_string, pearl_string_nature, roast_meat_0, roast_meat_0_nature, roast_meat_1, roast_meat_1_nature, roast_meat_2, roast_meat_2_nature, roast_meat_3, roast_meat_3_nature, roast_meat_4, roast_meat_4_nature, serpent_armlet, silk_scroll, silver_brooch, silver_cane, silver_goblet, silver_harness, silver_mask, silver_oil_lamp, silver_platter, silver_platter_earth, star_astrolabe, strong_spirits, vegetable_soup, vegetable_soup_nature

登记了变形、冻结与现表之间没变（14 件）：copper_ingot, leather_armor, leather_armor_earth, leather_armor_nature, leather_armor_sun, mithril_ingot, plate_cuirass, plate_cuirass_earth, plate_cuirass_nature, plate_cuirass_sun, quartz_cluster, shortsword, silver_ingot, steel_ingot

## 退役换件目标

- blood_flesh_scrap → toad_leg：在现表
- blood_flesh → eel_cut：在现表
- blood_flesh_prime → bear_paw：在现表
- quartz_cluster_nature → quartz_cluster：在现表
- raw_amber_nature → raw_amber：在现表
- blight_censer_sun → blight_censer：在现表
- brass_gear_sun → brass_gear：在现表
- copper_ingot_sun → copper_ingot：在现表
- copper_ore_sun → copper_ore：在现表
- gear_arm_sun → gear_arm：在现表
- gilded_goblet_sun → gilded_goblet：在现表
- iron_ore_sun → iron_ore：在现表
- mainspring_sun → mainspring：在现表
- nail_keg_sun → nail_keg：在现表
- oil_lamp_sun → oil_lamp：在现表
- pale_shard_sun → pale_shard：在现表
- rivet_box_sun → rivet_box：在现表
- silver_ingot_sun → silver_ingot：在现表
- silver_ore_sun → silver_ore：在现表
- steam_vent_sun → steam_vent：在现表
- steel_ingot_sun → steel_ingot：在现表

## 改名表自查（标签 / 信仰 / 章节）

- tags：faith:brute ← faith:violence；在现表 false；链 false
- tags：faith:sun ← faith:sunfire；在现表 false；链 false
- faiths：brute ← violence；在现表 true；链 false
- faiths：sun ← sunfire；在现表 true；链 false
- chapters：free_mode ← chapter_01；在现表 true；链 false

## 自造：链式、悬空、多旧名、改名又退役

原检查：0 条

| id | 一跳 | 一跳落地 | 链 | 走到底 | 走到底落地 | 备注 |
| --- | --- | --- | --- | --- | --- | --- |
| a | t | true | false | a → t | true |  |
| b | t | true | false | b → t | true |  |
| c | c1 | false | true | c → c1 → c2 | true |  |
| d | ghost | false | false | d → ghost | false |  |
| e | t | true | false | e → t | true | 同时在退役表 |
