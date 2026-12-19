# MOD-445 包内规则的回复倍率与每场限次（工具 tools/mod_445_bag_budget.gd 生成）

通用消耗品（标签 consumable + potion）四条规则，每 1 秒自发：0 固定回血 5 限 2 次；1 按属性 heal_amount 回血 + 固定扣耐力 2，限 1 次且另耗 1 耐力；2 固定回耐力 3 无限次；3 固定回血 1、限次写 0。
自身属性：max_hp 3、regen_hp 5、max_stamina -2、heal_amount 6。主人上限 5000、当前 50，实战 6.5 秒，固定种子。

| 场景 | UID | 倍率 / 加次 | 资源基础值（编译后） | 规则：固定获得量 / 按属性读取 / 每场限次 | 实战出手次数（规则 0..3） / 回血每次 | 一致 |
|---|---|---|---|---|---|---|
| 整件入包 · 对口（×1.5，+1 次） | 4 | ×1.5 / +1 | max_hp 5.0，regen_hp 8.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 8.0；限 3<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 2 + ResourceCost<br>2：stamina 5.0；无限<br>3：hp 2.0；限 2 | [3, 2, 6, 2] / [2.0, 2.0, 6.0, 6.0, 8.0, 8.0, 8.0] | ✓ |
| 同包同定义第二件 | 5 | ×1.5 / +1 | max_hp 5.0，regen_hp 8.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 8.0；限 3<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 2 + ResourceCost<br>2：stamina 5.0；无限<br>3：hp 2.0；限 2 | [3, 2, 6, 2] / [2.0, 2.0, 6.0, 6.0, 8.0, 8.0, 8.0] | ✓ |
| 同包标签不符（food 进 potion 包） | 6 | ×1.0 / +0 | max_hp 3.0，regen_hp 5.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 5.0；限 2<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 1 + ResourceCost<br>2：stamina 3.0；无限<br>3：hp 1.0；限 0 | [2, 1, 6, 1] / [1.0, 5.0, 5.0, 6.0] | ✓ |
| 包对口标签不符（potion 进只给 food_only 的包） | 7 | ×1.0 / +0 | max_hp 3.0，regen_hp 5.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 5.0；限 2<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 1 + ResourceCost<br>2：stamina 3.0；无限<br>3：hp 1.0；限 0 | [2, 1, 6, 1] / [1.0, 5.0, 5.0, 6.0] | ✓ |
| 中性包（×1，+0） | 8 | ×1.0 / +0 | max_hp 3.0，regen_hp 5.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 5.0；限 2<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 1 + ResourceCost<br>2：stamina 3.0；无限<br>3：hp 1.0；限 0 | [2, 1, 6, 1] / [1.0, 5.0, 5.0, 6.0] | ✓ |
| 跨两个包（都对口） | 11 | ×1.0 / +0 | max_hp 3.0，regen_hp 5.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 5.0；限 2<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 1 + ResourceCost<br>2：stamina 3.0；无限<br>3：hp 1.0；限 0 | [2, 1, 6, 1] / [1.0, 5.0, 5.0, 6.0] | ✓ |
| Q 包整件（×2.5，+2 次，对口为空 = 都给） | 12 | ×2.5 / +2 | max_hp 8.0，regen_hp 13.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 13.0；限 4<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 3 + ResourceCost<br>2：stamina 8.0；无限<br>3：hp 3.0；限 3 | [4, 3, 6, 3] / [3.0, 3.0, 3.0, 6.0, 6.0, 6.0, 13.0, 13.0, 13.0, 13.0] | ✓ |
| 无包棋盘 | 13 | ×1.0 / +0 | max_hp 3.0，regen_hp 5.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 5.0；限 2<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 1 + ResourceCost<br>2：stamina 3.0；无限<br>3：hp 1.0；限 0 | [2, 1, 6, 1] / [1.0, 5.0, 5.0, 6.0] | ✓ |
| 换包前：在 P | 16 | ×1.5 / +1 | max_hp 5.0，regen_hp 8.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 8.0；限 3<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 2 + ResourceCost<br>2：stamina 5.0；无限<br>3：hp 2.0；限 2 | — | ✓ |
| 换到 Q | 16 | ×2.5 / +2 | max_hp 8.0，regen_hp 13.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 13.0；限 4<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 3 + ResourceCost<br>2：stamina 8.0；无限<br>3：hp 3.0；限 3 | [4, 3, 6, 3] / [3.0, 3.0, 3.0, 6.0, 6.0, 6.0, 13.0, 13.0, 13.0, 13.0] | ✓ |
| 换回 P | 16 | ×1.5 / +1 | max_hp 5.0，regen_hp 8.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 8.0；限 3<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 2 + ResourceCost<br>2：stamina 5.0；无限<br>3：hp 2.0；限 2 | — | ✓ |
| 次场重编译 · 第一次 | 4 | ×1.5 / +1 | max_hp 5.0，regen_hp 8.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 8.0；限 3<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 2 + ResourceCost<br>2：stamina 5.0；无限<br>3：hp 2.0；限 2 | — | ✓ |
| 次场重编译 · 第二次 | 4 | ×1.5 / +1 | max_hp 5.0，regen_hp 8.0，max_stamina -2.0，heal_amount 6.0 | 0：hp 8.0；限 3<br>1：stamina -2.0，hp 读 heal_amount（写 1.0）；限 2 + ResourceCost<br>2：stamina 5.0；无限<br>3：hp 2.0；限 2 | — | ✓ |

## 副本与原件

- ✓ two_copies_apart：true
- ✓ scaled_not_def：true
- ✓ unlimited_rule_shared：false
- ✓ neutral_shares_def：true
- ✓ across_bag_of：0
- ✓ recompile_same：true
- ✓ def_potion：true
- ✓ def_wide：true
- ✓ def_food：true
- ✓ bags_unchanged：true

不符 0 项
