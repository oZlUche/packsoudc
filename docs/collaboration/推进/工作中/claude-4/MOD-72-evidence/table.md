Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

# MOD-72 阵型背包预设与换件失效（L2-09 演练，马库斯 line 布局；a2_gear 持 02S1 / 02S3 / 02S4）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| formation.preset | MOD-72 | true | ["MOD-23"] | mod72 (preset + switch) | true |

## 调用点

- run bag screen: write the preset / edit the bag (only while in the bag) → `Mod72Flow.write(st, picks) / Mod72Flow.bag_do(st, op, key, at, rot)`
- bag screen preview: which slots still point at their item → `Mod72Flow.look(st, cfg) (Mod72Preset.check)`
- fight start (auto opening) → `Mod72Flow.start(st, cfg) once, then Mod72Flow.fight(st); Mod72Flow.end(st) after`
- run save → `Mod72Run.save(cfg, st) / Mod72Run.restore(d)`
- 宿主需要：picks by item uid from the run's bag (a same-named new item must not take an old pick); the bag layer passes names only for valid slots（P07MarcusFormationPractice.play / plan_of take picks as layout item names and rebuild the board each fight (core/run/faith/p07_marcus_formation_practice.gd)）

## 全开（关：无）

| 背包 | 件数 | 整份 | 槽位 | 开场目标 s1 / s3 / s4 | 齐步 | 延后 | 接力 | 结束 / 敌剩血 |
|---|---|---|---|---|---|---|---|---|
| 不动 | 4 | 有效 | s1 ✓、s3 ✓、s4 ✓ | sword+axe / axe / axe→sword | 2 | 1 | 0 | 12.0 秒 / 180 |
| 卸斧 | 3 | 有效 | s1 gone、s3 gone、s4 gone | — / — / — | 0 | 0 | 0 | 12.0 秒 / 301 |
| 卸斧后装回 | 4 | 有效 | s1 ✓、s3 ✓、s4 ✓ | sword+axe / axe / axe→sword | 2 | 1 | 0 | 12.0 秒 / 180 |
| 同名换斧 | 4 | 有效 | s1 replaced、s3 replaced、s4 replaced | — / — / — | 0 | 0 | 0 | 12.0 秒 / 180 |
| 换趟 | 4 | other_trip | s1 other_trip、s3 other_trip、s4 other_trip | — / — / — | 0 | 0 | 0 | 12.0 秒 / 180 |
| 旧档缺 rev | 4 | old_save | s1 old_save、s3 old_save、s4 old_save | — / — / — | 0 | 0 | 0 | 12.0 秒 / 180 |

## 关预设（= 原演练按件名取目标）（关：formation.preset）

| 背包 | 件数 | 整份 | 槽位 | 开场目标 s1 / s3 / s4 | 齐步 | 延后 | 接力 | 结束 / 敌剩血 |
|---|---|---|---|---|---|---|---|---|
| 不动 | 4 | 有效 | s1 ✓、s3 ✓、s4 ✓ | sword+axe / axe / axe→sword | 2 | 1 | 0 | 12.0 秒 / 180 |
| 卸斧 | 3 | 有效 | s1 gone、s3 gone、s4 gone | — / — / — | 0 | 0 | 0 | 12.0 秒 / 301 |
| 卸斧后装回 | 4 | 有效 | s1 ✓、s3 ✓、s4 ✓ | sword+axe / axe / axe→sword | 2 | 1 | 0 | 12.0 秒 / 180 |
| 同名换斧 | 4 | 有效 | s1 replaced、s3 replaced、s4 replaced | sword+axe / axe / axe→sword | 2 | 1 | 0 | 12.0 秒 / 180 |
| 换趟 | 4 | other_trip | s1 other_trip、s3 other_trip、s4 other_trip | sword+axe / axe / axe→sword | 2 | 1 | 0 | 12.0 秒 / 180 |
| 旧档缺 rev | 4 | old_save | s1 old_save、s3 old_save、s4 old_save | sword+axe / axe / axe→sword | 2 | 1 | 0 | 12.0 秒 / 180 |

## 关齐步（MOD-23）（关：layout.step）

| 背包 | 件数 | 整份 | 槽位 | 开场目标 s1 / s3 / s4 | 齐步 | 延后 | 接力 | 结束 / 敌剩血 |
|---|---|---|---|---|---|---|---|---|
| 不动 | 4 | 有效 | s1 ✓、s3 ✓、s4 ✓ | — / axe / axe→sword | 0 | 1 | 0 | 12.0 秒 / 190 |
| 卸斧 | 3 | 有效 | s1 gone、s3 gone、s4 gone | — / — / — | 0 | 0 | 0 | 12.0 秒 / 301 |
| 卸斧后装回 | 4 | 有效 | s1 ✓、s3 ✓、s4 ✓ | — / axe / axe→sword | 0 | 1 | 0 | 12.0 秒 / 190 |
| 同名换斧 | 4 | 有效 | s1 replaced、s3 replaced、s4 replaced | — / — / — | 0 | 0 | 0 | 12.0 秒 / 180 |
| 换趟 | 4 | other_trip | s1 other_trip、s3 other_trip、s4 other_trip | — / — / — | 0 | 0 | 0 | 12.0 秒 / 180 |
| 旧档缺 rev | 4 | old_save | s1 old_save、s3 old_save、s4 old_save | — / — / — | 0 | 0 | 0 | 12.0 秒 / 180 |

## 对照：原演练 a2_gear（先选目标后卸斧）

- 计划目标 sword+axe / axe / axe→sword；卸下 ["axe"]；齐步 0、延后 0、接力 0

## 多格盾旋转（a1_hold，02S2 → 鸢盾，另持 02P2）

| 背包 | 修订 | 槽位 | 计划有守线 | 计划有盾阵 |
|---|---|---|---|---|
| 原样 | 0 | s2 ✓ | 是 | 是 |
| 转 1 | 1 | s2 moved | 否 | 是 |
| 转回 0 | 2 | s2 ✓ | 是 | 是 |

## 5 秒 / 6 秒边界（a2_edges，持 02P2、02P4、02S1、02S4）

| 情形 | 齐步 / 接力 | 4.9 秒格挡 | 5.0 秒格挡 | 掩护时刻（秒） | 与只持被动的原演练逐事件相同 |
|---|---|---|---|---|---|
| 预设有效 | 2 / 1 | 11 | 9 | 0.9、1.0、1.8、2.0、2.7、3.0、3.6、4.0、4.5、5.0、5.4 | 否 |
| 换剑后（两槽 replaced） | 0 / 0 | 11 | 9 | 0.9、1.0、1.8、2.0、2.7、3.0、3.6、4.0、4.5、5.0、5.4 | 是 |

