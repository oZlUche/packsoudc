# P07-0 大地牌池基线

由 `tools/p07/earth_pool.gd` 生成：真实开局（自由模式、真实牌表与 buff 内容），不存档。判定 = `LevelModule.eligible`，原因 = `EarthPool.why_not`（与判定逐张对照）。
试摆期间出征前 BAN 可写范围：空（不占单局禁用、重选次数）。暂不改牌池和卡组。

牌表分组（大地 41 张）：{ "base": 9, "once": 9, "qual": 10, "upgrade": 10, "hidden": 3 }。质变位出现在开局、等级 [6, 12, 18, 24, 30]。

## 状态 default · 奉 `earth`

- 可抽 26 张：god_earth_camp（normal）, god_earth_compress（normal）, god_earth_dig（normal）, god_earth_echo（qual）, god_earth_gem（normal）, god_earth_grounded（normal）, god_earth_heavy（normal）, god_earth_jade（normal）, god_earth_light（qual）, god_earth_myriad（qual）, god_earth_pillar（qual）, god_earth_practice（qual）, god_earth_quake（normal）, god_earth_ram（normal）, god_earth_ranges（normal）, god_earth_rock（qual）, god_earth_select（normal）, god_earth_sisyphus（normal）, god_earth_sky（qual）, god_earth_stone（qual）, god_earth_strive（normal）, god_earth_thick（normal）, god_earth_toil（qual）, god_earth_train（qual）, god_earth_tunnel（normal）, god_earth_vital（normal）
- 不可抽 · `after:god_earth_compress`：god_earth_refine
- 不可抽 · `after:god_earth_pillar`：god_earth_pillar_sky
- 不可抽 · `base:god_earth_echo`：god_earth_echo_up
- 不可抽 · `base:god_earth_light`：god_earth_light_up
- 不可抽 · `base:god_earth_myriad`：god_earth_myriad_up
- 不可抽 · `base:god_earth_pillar`：god_earth_pillar_up
- 不可抽 · `base:god_earth_practice`：god_earth_practice_up
- 不可抽 · `base:god_earth_rock`：god_earth_rock_up
- 不可抽 · `base:god_earth_sky`：god_earth_sky_up
- 不可抽 · `base:god_earth_stone`：god_earth_stone_up
- 不可抽 · `base:god_earth_toil`：god_earth_toil_up
- 不可抽 · `base:god_earth_train`：god_earth_train_up
- 不可抽 · `hidden`：god_earth_select_0, god_earth_select_1, god_earth_select_2
- 质变位有神的质变牌：有；普通选牌里的通用牌 9 张
- 抽 200 次普通选牌：出现 25 种，其中大地 16 种，隐藏牌 0 种
- 抽 200 次质变位：出现 10 种，其中大地 10 种，隐藏牌 0 种

## 状态 prereq · 奉 `earth`

- 可抽 27 张：god_earth_camp（normal）, god_earth_dig（normal）, god_earth_echo_up（qual）, god_earth_gem（normal）, god_earth_grounded（normal）, god_earth_heavy（normal）, god_earth_jade（normal）, god_earth_light_up（qual）, god_earth_myriad_up（qual）, god_earth_pillar_sky（normal）, god_earth_pillar_up（qual）, god_earth_practice_up（qual）, god_earth_quake（normal）, god_earth_ram（normal）, god_earth_ranges（normal）, god_earth_refine（normal）, god_earth_rock_up（qual）, god_earth_select（normal）, god_earth_sisyphus（normal）, god_earth_sky_up（qual）, god_earth_stone_up（qual）, god_earth_strive（normal）, god_earth_thick（normal）, god_earth_toil_up（qual）, god_earth_train_up（qual）, god_earth_tunnel（normal）, god_earth_vital（normal）
- 不可抽 · `hidden`：god_earth_select_0, god_earth_select_1, god_earth_select_2
- 不可抽 · `taken`：god_earth_compress, god_earth_echo, god_earth_light, god_earth_myriad, god_earth_pillar, god_earth_practice, god_earth_rock, god_earth_sky, god_earth_stone, god_earth_toil, god_earth_train
- 质变位有神的质变牌：有；普通选牌里的通用牌 9 张
- 抽 200 次普通选牌：出现 26 种，其中大地 17 种，隐藏牌 0 种
- 抽 200 次质变位：出现 10 种，其中大地 10 种，隐藏牌 0 种

## 状态 all_quals · 奉 `earth`

- 可抽 17 张：god_earth_camp（normal）, god_earth_compress（normal）, god_earth_dig（normal）, god_earth_gem（normal）, god_earth_grounded（normal）, god_earth_heavy（normal）, god_earth_jade（normal）, god_earth_pillar_sky（normal）, god_earth_quake（normal）, god_earth_ram（normal）, god_earth_ranges（normal）, god_earth_select（normal）, god_earth_sisyphus（normal）, god_earth_strive（normal）, god_earth_thick（normal）, god_earth_tunnel（normal）, god_earth_vital（normal）
- 不可抽 · `after:god_earth_compress`：god_earth_refine
- 不可抽 · `hidden`：god_earth_select_0, god_earth_select_1, god_earth_select_2
- 不可抽 · `taken`：god_earth_echo, god_earth_echo_up, god_earth_light, god_earth_light_up, god_earth_myriad, god_earth_myriad_up, god_earth_pillar, god_earth_pillar_up, god_earth_practice, god_earth_practice_up, god_earth_rock, god_earth_rock_up, god_earth_sky, god_earth_sky_up, god_earth_stone, god_earth_stone_up, god_earth_toil, god_earth_toil_up, god_earth_train, god_earth_train_up
- 质变位有神的质变牌：没有（改出通用牌）；普通选牌里的通用牌 9 张
- 抽 200 次普通选牌：出现 26 种，其中大地 17 种，隐藏牌 0 种
- 抽 200 次质变位：出现 9 种，其中大地 0 种，隐藏牌 0 种

## 状态 brute · 奉 `brute`

- 可抽 0 张：
- 不可抽 · `hidden`：god_earth_select_0, god_earth_select_1, god_earth_select_2
- 不可抽 · `other_god`：god_earth_camp, god_earth_compress, god_earth_dig, god_earth_echo, god_earth_echo_up, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_light, god_earth_light_up, god_earth_myriad, god_earth_myriad_up, god_earth_pillar, god_earth_pillar_sky, god_earth_pillar_up, god_earth_practice, god_earth_practice_up, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_refine, god_earth_rock, god_earth_rock_up, god_earth_select, god_earth_sisyphus, god_earth_sky, god_earth_sky_up, god_earth_stone, god_earth_stone_up, god_earth_strive, god_earth_thick, god_earth_toil, god_earth_toil_up, god_earth_train, god_earth_train_up, god_earth_tunnel, god_earth_vital
- 质变位有神的质变牌：有；普通选牌里的通用牌 9 张
- 抽 200 次普通选牌：出现 20 种，其中大地 0 种，隐藏牌 0 种
- 抽 200 次质变位：出现 10 种，其中大地 0 种，隐藏牌 0 种

## 状态 faithless · 奉 ``

- 可抽 0 张：
- 不可抽 · `hidden`：god_earth_select_0, god_earth_select_1, god_earth_select_2
- 不可抽 · `other_god`：god_earth_camp, god_earth_compress, god_earth_dig, god_earth_echo, god_earth_echo_up, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_light, god_earth_light_up, god_earth_myriad, god_earth_myriad_up, god_earth_pillar, god_earth_pillar_sky, god_earth_pillar_up, god_earth_practice, god_earth_practice_up, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_refine, god_earth_rock, god_earth_rock_up, god_earth_select, god_earth_sisyphus, god_earth_sky, god_earth_sky_up, god_earth_stone, god_earth_stone_up, god_earth_strive, god_earth_thick, god_earth_toil, god_earth_toil_up, god_earth_train, god_earth_train_up, god_earth_tunnel, god_earth_vital
- 质变位有神的质变牌：没有（改出通用牌）；普通选牌里的通用牌 9 张
- 抽 200 次普通选牌：出现 9 种，其中大地 0 种，隐藏牌 0 种
- 抽 200 次质变位：出现 9 种，其中大地 0 种，隐藏牌 0 种
