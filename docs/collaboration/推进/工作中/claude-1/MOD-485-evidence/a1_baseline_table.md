## MOD-485 通用战斗基线：缺键、倍率与固定加成

共 11 例；对不上 0 例。

| 样例 | 角色基线 | 增益 | 共用对象 | 属性 | 复算 | 字典 | 编译 | 生命上限 | 对上 |
|---|---|---|---|---|---|---|---|---|---|
| 无增益 | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0 |  | 是 | max_hp | 40.0 | 40.0 | 40.0000 | 40.0000 | 是 |
|  |  |  |  | max_stamina | 80.0 | 80.0 | 80.0000 |  |  |
|  |  |  |  | regen_stamina | 5.0 | 5.0 | 5.0000 |  |  |
| 空基线无增益 | null | — | 是 | （null，编译走默认） | | | | 25.0000 | 是 |
| 只有加值 | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0 | max_hp·加·10.0；regen_stamina·加·2.0；regen_hp·加·1.5 | 否 | max_hp | 50.0 | 50.0 | 50.0000 | 50.0000 | 是 |
|  |  |  |  | max_stamina | 80.0 | 80.0 | 80.0000 |  |  |
|  |  |  |  | regen_hp | 1.5 | 1.5 | 1.5000 |  |  |
|  |  |  |  | regen_stamina | 7.0 | 7.0 | 7.0000 |  |  |
| 只有倍率 | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0 | max_hp·乘·50.0；haste·乘·20.0；damage·乘·30.0 | 否 | damage | 0.0 | 0.0 | 0.0000 | 60.0000 | 是 |
|  |  |  |  | haste | 1.2 | 1.2 | 1.2000 |  |  |
|  |  |  |  | max_hp | 60.0 | 60.0 | 60.0000 |  |  |
|  |  |  |  | max_stamina | 80.0 | 80.0 | 80.0000 |  |  |
|  |  |  |  | regen_stamina | 5.0 | 5.0 | 5.0000 |  |  |
| 先乘后加 | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0 | max_hp·加·10.0；max_hp·乘·30.0；max_hp·乘·20.0 | 否 | max_hp | 70.0 | 70.0 | 70.0000 | 70.0000 | 是 |
|  |  |  |  | max_stamina | 80.0 | 80.0 | 80.0000 |  |  |
|  |  |  |  | regen_stamina | 5.0 | 5.0 | 5.0000 |  |  |
| 正负加成 | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0 | max_stamina·加·15.0；max_stamina·乘·40.0；max_stamina·加·-5.0；max_stamina·乘·-60.0；max_stamina·加·0.5 | 否 | max_hp | 40.0 | 40.0 | 40.0000 | 40.0000 | 是 |
|  |  |  |  | max_stamina | 74.5 | 74.5 | 74.5000 |  |  |
|  |  |  |  | regen_stamina | 5.0 | 5.0 | 5.0000 |  |  |
| 倍率 −150% | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0 | max_hp·乘·-150.0 | 否 | max_hp | -20.0 | -20.0 | -20.0000 | 0.0000 | 是 |
|  |  |  |  | max_stamina | 80.0 | 80.0 | 80.0000 |  |  |
|  |  |  |  | regen_stamina | 5.0 | 5.0 | 5.0000 |  |  |
| 暴击率缺键 · 乘 | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0 | crit_chance·乘·50.0 | 否 | crit_chance | 0.15 | 0.15 | 0.1500 | 40.0000 | 是 |
|  |  |  |  | max_hp | 40.0 | 40.0 | 40.0000 |  |  |
|  |  |  |  | max_stamina | 80.0 | 80.0 | 80.0000 |  |  |
|  |  |  |  | regen_stamina | 5.0 | 5.0 | 5.0000 |  |  |
| 暴击率缺键 · 加 | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0 | crit_chance·加·0.05 | 否 | crit_chance | 0.05 | 0.05 | 0.0500 | 40.0000 | 是 |
|  |  |  |  | max_hp | 40.0 | 40.0 | 40.0000 |  |  |
|  |  |  |  | max_stamina | 80.0 | 80.0 | 80.0000 |  |  |
|  |  |  |  | regen_stamina | 5.0 | 5.0 | 5.0000 |  |  |
| 显式 0 的速度 · 乘 | max_hp 40.0，max_stamina 80.0，regen_stamina 5.0，haste 0.0 | haste·乘·50.0 | 否 | haste | 0.0 | 0.0 | 0.0000 | 40.0000 | 是 |
|  |  |  |  | max_hp | 40.0 | 40.0 | 40.0000 |  |  |
|  |  |  |  | max_stamina | 80.0 | 80.0 | 80.0000 |  |  |
|  |  |  |  | regen_stamina | 5.0 | 5.0 | 5.0000 |  |  |
| 空基线 · 加 | null | max_hp·加·5.0 | 否 | max_hp | 30.0 | 30.0 | 30.0000 | 30.0000 | 是 |
|  |  |  |  | max_stamina | 100.0 | 100.0 | 100.0000 |  |  |
|  |  |  |  | regen_stamina | 8.0 | 8.0 | 8.0000 |  |  |
