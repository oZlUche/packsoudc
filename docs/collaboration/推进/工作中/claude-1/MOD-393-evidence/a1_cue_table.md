## MOD-393 拿放音效：材质归类 vs 音效表

物品 892 件；归类 {"cloth":188,"leather":242,"metal":462}；原因 {"bag":7,"default":188,"group":697}；两组都命中 28 件；对不上或缺声 0 件。读表错误 0 条。

### 6 个拿放键

| 键 | 解到 | 别名 | 查表 | 文件 | 在不在 |
|---|---|---|---|---|---|
| `bag.pick.metal` | `bag.pick.metal` |  | found | sfx/bag_pick_metal.ogg | 是 |
| `bag.place.metal` | `bag.place.metal` |  | found | sfx/bag_place_metal.ogg | 是 |
| `bag.pick.leather` | `bag.pick.leather` |  | found | sfx/bag_pick_leather.ogg | 是 |
| `bag.place.leather` | `bag.place.leather` |  | found | sfx/bag_place_leather.ogg | 是 |
| `bag.pick.cloth` | `bag.pick.cloth` |  | found | sfx/bag_pick_cloth.ogg | 是 |
| `bag.place.cloth` | `bag.place.cloth` |  | found | sfx/bag_place_cloth.ogg | 是 |

### 归类来源（类 ← 第一个命中的标签 / 原因）

| 来源 | 件数 |
|---|---|
| cloth ← default | 188 |
| leather ← bag | 7 |
| leather ← bone | 102 |
| leather ← clay | 15 |
| leather ← leather | 31 |
| leather ← wood | 87 |
| metal ← gem | 38 |
| metal ← heavy | 140 |
| metal ← metal | 265 |
| metal ← stone | 19 |

### 两组都命中的物品（金属组在前，皮组被挡住）

| 物品 | 材质 | 标签 | 命中 | 归类 |
|---|---|---|---|---|
| `bone_great_axe` | bone | weapon、melee、burst、two_hand、heavy、bleed | metal/heavy（tag），leather/bone（material） | metal |
| `bone_great_axe_brute` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:brute | metal/heavy（tag），leather/bone（material） | metal |
| `bone_great_axe_earth` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:earth | metal/heavy（tag），leather/bone（material） | metal |
| `bone_great_axe_sun` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:sun | metal/heavy（tag），leather/bone（material） | metal |
| `bone_great_club` | bone | weapon、melee、burst、two_hand、heavy、bleed | metal/heavy（tag），leather/bone（material） | metal |
| `bone_great_club_brute` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:brute | metal/heavy（tag），leather/bone（material） | metal |
| `bone_great_club_earth` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:earth | metal/heavy（tag），leather/bone（material） | metal |
| `bone_great_club_sun` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:sun | metal/heavy（tag），leather/bone（material） | metal |
| `bone_greatsword` | bone | weapon、melee、burst、two_hand、heavy | metal/heavy（tag），leather/bone（material） | metal |
| `bone_greatsword_brute` | bone | weapon、melee、burst、two_hand、heavy、faith:brute | metal/heavy（tag），leather/bone（material） | metal |
| `bone_greatsword_earth` | bone | weapon、melee、burst、two_hand、heavy、faith:earth | metal/heavy（tag），leather/bone（material） | metal |
| `bone_greatsword_sun` | bone | weapon、melee、burst、two_hand、heavy、faith:sun | metal/heavy（tag），leather/bone（material） | metal |
| `boneiron_club` | bone | weapon、melee、burst、two_hand、heavy、bleed | metal/heavy（tag），leather/bone（material） | metal |
| `boneiron_club_brute` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:brute | metal/heavy（tag），leather/bone（material） | metal |
| `boneiron_club_earth` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:earth | metal/heavy（tag），leather/bone（material） | metal |
| `boneiron_club_sun` | bone | weapon、melee、burst、two_hand、heavy、bleed、faith:sun | metal/heavy（tag），leather/bone（material） | metal |
| `club` | wood | weapon、melee、burst、two_hand、heavy | metal/heavy（tag），leather/wood（material） | metal |
| `club_brute` | wood | weapon、melee、burst、two_hand、heavy、faith:brute | metal/heavy（tag），leather/wood（material） | metal |
| `club_earth` | wood | weapon、melee、burst、two_hand、heavy、faith:earth | metal/heavy（tag），leather/wood（material） | metal |
| `club_sun` | wood | weapon、melee、burst、two_hand、heavy、faith:sun | metal/heavy（tag），leather/wood（material） | metal |
| `great_club` | wood | weapon、melee、burst、two_hand、heavy | metal/heavy（tag），leather/wood（material） | metal |
| `great_club_brute` | wood | weapon、melee、burst、two_hand、heavy、faith:brute | metal/heavy（tag），leather/wood（material） | metal |
| `great_club_earth` | wood | weapon、melee、burst、two_hand、heavy、faith:earth | metal/heavy（tag），leather/wood（material） | metal |
| `great_club_sun` | wood | weapon、melee、burst、two_hand、heavy、faith:sun | metal/heavy（tag），leather/wood（material） | metal |
| `thunder_boneiron_club` | bone | weapon、melee、burst、two_hand、heavy、bleed、lightning、no_random_source | metal/heavy（tag），leather/bone（material） | metal |
| `thunder_boneiron_club_brute` | bone | weapon、melee、burst、two_hand、heavy、bleed、lightning、no_random_source、faith:brute | metal/heavy（tag），leather/bone（material） | metal |
| `thunder_boneiron_club_earth` | bone | weapon、melee、burst、two_hand、heavy、bleed、lightning、no_random_source、faith:earth | metal/heavy（tag），leather/bone（material） | metal |
| `thunder_boneiron_club_sun` | bone | weapon、melee、burst、two_hand、heavy、bleed、lightning、no_random_source、faith:sun | metal/heavy（tag），leather/bone（material） | metal |
