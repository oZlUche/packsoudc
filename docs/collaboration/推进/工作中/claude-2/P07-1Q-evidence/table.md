# P07-1Q 出征前暂避一张大地牌 · 整趟演练记录

由 `tools/p07/earth_pool_plan.gd -- --table=<out.md>` 生成。

**真实部分**：`tools/p07/earth_pool.gd` 的 default 开局（自由模式、真实牌表与 buff 内容，种子 1，奉 `earth`，第 1 级，欠开局质变位）；发牌、重选、拿牌都走真实 `LevelModule`（资格、权重、保底、抽牌计数）；存读走 `RunSave.to_text` / `RunSave.from_text`。
**构造部分**：重选次数设为 2（相当于万神院给的）；不欠选牌时直接把经验设到下一级；拿牌按固定规则（有 `god_earth_compress` 就拿它，否则拿第一张）；第 3 批重选一次；反例里的牌表覆盖、本局移除列表和改信写在各节标题里。每批的「默认原局」是同一状态的另一份副本、不带暂避直接发牌（同一抽牌计数）。
牌表现有大地普通牌 17 张可暂避、1 张受保护；每次摆 3 张。下面的张数都是运行时读出来的。

## 组 none：无配置

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | qual | default | — | 10 | — | `god_earth_rock, god_earth_light, god_earth_pillar` | — | `god_earth_rock` | 0 → 1 | `god_earth_rock, god_earth_light, god_earth_pillar` | 是 | 是 |
| 2 | 2 | normal | default | — | 25 | — | `god_earth_strive, god_earth_thick, god_earth_dig` | — | `god_earth_strive` | 1 → 2 | `god_earth_strive, god_earth_thick, god_earth_dig` | 是 | 是 |
| 3 | 3 | normal | default | — | 25 | — | `god_earth_thick, god_earth_heavy, card_stamina_flat` | `god_earth_thick, god_earth_heavy, card_stamina_flat` → `card_vitality, god_earth_compress, god_earth_vital` · 2 → 1 | `god_earth_compress` | 2 → 4 | `god_earth_thick, god_earth_heavy, card_stamina_flat（→ card_vitality, god_earth_compress, god_earth_vital）` | 是 | 是 |
| 4 | 4 | normal | default | — | 25 | — | `card_next_search, god_earth_thick, card_hp_pct` | — | `card_next_search` | 4 → 5 | `card_next_search, god_earth_thick, card_hp_pct` | 是 | 是 |
| 5 | 5 | normal | default | — | 25 | — | `card_vitality, card_stamina_flat, god_earth_dig` | — | `card_vitality` | 5 → 6 | `card_vitality, card_stamina_flat, god_earth_dig` | 是 | 是 |
| 6 | 6 | normal | default | — | 25 | — | `god_earth_camp, god_earth_grounded, god_earth_jade` | — | `god_earth_camp` | 6 → 7 | `god_earth_camp, god_earth_grounded, god_earth_jade` | 是 | 是 |
| 7 | 6 | qual | default | — | 10 | — | `god_earth_light, god_earth_train, god_earth_sky` | — | `god_earth_light` | 7 → 8 | `god_earth_light, god_earth_train, god_earth_sky` | 是 | 是 |
| 8 | 7 | normal | default | — | 25 | — | `god_earth_quake, card_hp_flat, god_earth_dig` | — | `god_earth_quake` | 8 → 9 | `god_earth_quake, card_hp_flat, god_earth_dig` | 是 | 是 |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（qual）合法 10 张：`god_earth_echo, god_earth_light, god_earth_myriad, god_earth_pillar, god_earth_practice, god_earth_rock, god_earth_sky, god_earth_stone, god_earth_toil, god_earth_train`
- 第 2 批（normal）合法 25 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`
- 第 4 批（normal）合法 25 张：比上一个同类批次多了 `god_earth_refine`，少了 `god_earth_compress`
- 第 7 批（qual）合法 10 张：比上一个同类批次多了 `god_earth_rock_up`，少了 `god_earth_rock`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 1；暂避只记在本趟快照里（``）。

## 组 hit：配置命中（暂避 `god_earth_thick`）

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | qual | kind | `qual` | 10 | — | `god_earth_rock, god_earth_light, god_earth_pillar` | — | `god_earth_rock` | 0 → 1 | `god_earth_rock, god_earth_light, god_earth_pillar` | 是 | 是 |
| 2 | 2 | normal | applied | — | 25 | `god_earth_thick` | `god_earth_sisyphus, god_earth_strive, god_earth_dig` | — | `god_earth_sisyphus` | 1 → 2 | `god_earth_strive, god_earth_thick, god_earth_dig` | 是 | 否（暂避生效，`god_earth_thick` 不在） |
| 3 | 3 | normal | applied | — | 24 | `god_earth_thick` | `god_earth_strive, god_earth_grounded, card_stamina_flat` | `god_earth_strive, god_earth_grounded, card_stamina_flat` → `card_stamina_pct, god_earth_camp, god_earth_vital` · 2 → 1 | `card_stamina_pct` | 2 → 4 | `god_earth_thick, god_earth_grounded, card_stamina_flat（→ card_vitality, god_earth_compress, god_earth_vital）` | 是 | 否（暂避生效，`god_earth_thick` 不在） |
| 4 | 4 | normal | applied | — | 24 | `god_earth_thick` | `card_next_search, god_earth_strive, card_hp_pct` | — | `card_next_search` | 4 → 5 | `card_next_search, god_earth_thick, card_hp_pct` | 是 | 否（暂避生效，`god_earth_thick` 不在） |
| 5 | 5 | normal | applied | — | 24 | `god_earth_thick` | `card_vitality, card_rest, god_earth_compress` | — | `god_earth_compress` | 5 → 6 | `card_vitality, card_rest, god_earth_compress` | 是 | 是 |
| 6 | 6 | normal | applied | — | 24 | `god_earth_thick` | `card_vitality, god_earth_gem, god_earth_heavy` | — | `card_vitality` | 6 → 7 | `god_earth_camp, god_earth_grounded, god_earth_heavy` | 是 | 否（暂避生效，`god_earth_thick` 不在） |
| 7 | 6 | qual | kind | `qual` | 10 | — | `god_earth_light, god_earth_train, god_earth_sky` | — | `god_earth_light` | 7 → 8 | `god_earth_light, god_earth_train, god_earth_sky` | 是 | 是 |
| 8 | 7 | normal | applied | — | 24 | `god_earth_thick` | `god_earth_heavy, card_hp_flat, god_earth_camp` | — | `god_earth_heavy` | 8 → 9 | `god_earth_jade, card_hp_flat, god_earth_dig` | 是 | 否（暂避生效，`god_earth_thick` 不在） |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（qual）合法 10 张：`god_earth_echo, god_earth_light, god_earth_myriad, god_earth_pillar, god_earth_practice, god_earth_rock, god_earth_sky, god_earth_stone, god_earth_toil, god_earth_train`
- 第 2 批（normal）合法 25 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`
- 第 3 批（normal）合法 24 张：比上一个同类批次少了 `god_earth_sisyphus`
- 第 6 批（normal）合法 24 张：比上一个同类批次多了 `god_earth_refine`，少了 `god_earth_compress`
- 第 7 批（qual）合法 10 张：比上一个同类批次多了 `god_earth_rock_up`，少了 `god_earth_rock`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 1；暂避只记在本趟快照里（`god_earth_thick`）。

## 组 miss：配置未命中（暂避 `god_earth_refine`，要先拿 `god_earth_compress`）

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | qual | kind | `qual` | 10 | — | `god_earth_rock, god_earth_light, god_earth_pillar` | — | `god_earth_rock` | 0 → 1 | `god_earth_rock, god_earth_light, god_earth_pillar` | 是 | 是 |
| 2 | 2 | normal | miss | `after:god_earth_compress` | 25 | — | `god_earth_strive, god_earth_thick, god_earth_dig` | — | `god_earth_strive` | 1 → 2 | `god_earth_strive, god_earth_thick, god_earth_dig` | 是 | 是 |
| 3 | 3 | normal | miss | `after:god_earth_compress` | 25 | — | `god_earth_thick, god_earth_heavy, card_stamina_flat` | `god_earth_thick, god_earth_heavy, card_stamina_flat` → `card_vitality, god_earth_compress, god_earth_vital` · 2 → 1 | `god_earth_compress` | 2 → 4 | `god_earth_thick, god_earth_heavy, card_stamina_flat（→ card_vitality, god_earth_compress, god_earth_vital）` | 是 | 是 |
| 4 | 4 | normal | applied | — | 25 | `god_earth_refine` | `card_next_search, god_earth_thick, card_hp_pct` | — | `card_next_search` | 4 → 5 | `card_next_search, god_earth_thick, card_hp_pct` | 是 | 是 |
| 5 | 5 | normal | applied | — | 25 | `god_earth_refine` | `card_vitality, card_rest, god_earth_dig` | — | `card_vitality` | 5 → 6 | `card_vitality, card_stamina_flat, god_earth_dig` | 是 | 否（暂避生效，`god_earth_refine` 不在） |
| 6 | 6 | normal | applied | — | 25 | `god_earth_refine` | `god_earth_camp, god_earth_grounded, god_earth_heavy` | — | `god_earth_camp` | 6 → 7 | `god_earth_camp, god_earth_grounded, god_earth_jade` | 是 | 否（暂避生效，`god_earth_refine` 不在） |
| 7 | 6 | qual | kind | `qual` | 10 | — | `god_earth_light, god_earth_train, god_earth_sky` | — | `god_earth_light` | 7 → 8 | `god_earth_light, god_earth_train, god_earth_sky` | 是 | 是 |
| 8 | 7 | normal | applied | — | 25 | `god_earth_refine` | `god_earth_jade, card_hp_flat, god_earth_dig` | — | `god_earth_jade` | 8 → 9 | `god_earth_quake, card_hp_flat, god_earth_dig` | 是 | 否（暂避生效，`god_earth_refine` 不在） |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（qual）合法 10 张：`god_earth_echo, god_earth_light, god_earth_myriad, god_earth_pillar, god_earth_practice, god_earth_rock, god_earth_sky, god_earth_stone, god_earth_toil, god_earth_train`
- 第 2 批（normal）合法 25 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`
- 第 4 批（normal）合法 25 张：比上一个同类批次多了 `god_earth_refine`，少了 `god_earth_compress`
- 第 7 批（qual）合法 10 张：比上一个同类批次多了 `god_earth_rock_up`，少了 `god_earth_rock`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 1；暂避只记在本趟快照里（`god_earth_refine`）。

## 存读演练快照：当趟不变，下趟才更新（组 hit）

- 出发时草稿 `god_earth_thick`，玩到第 3 批后存档；读档的那边草稿已经改成 `god_earth_gem`。读回：成功，本趟暂避仍是 `god_earth_thick`。
- 之后各玩 3 批：读档的那趟和没存读的那趟每批发牌、抽牌计数完全一致。
- 读档那边重新出发：新的一趟暂避 `god_earth_gem`（下趟才更新）。

## 反例

### 变更定义（构造：存档里的暂避是牌表里没有的 `god_earth_retired`）

读回或出发时的提示：`[{ "id": "god_earth_retired", "why": "unknown" }]`；本趟暂避 ``。

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | qual | default | — | 10 | — | `god_earth_rock, god_earth_light, god_earth_pillar` | — | `god_earth_rock` | 0 → 1 | `god_earth_rock, god_earth_light, god_earth_pillar` | 是 | 是 |
| 2 | 2 | normal | default | — | 25 | — | `god_earth_strive, god_earth_thick, god_earth_dig` | — | `god_earth_strive` | 1 → 2 | `god_earth_strive, god_earth_thick, god_earth_dig` | 是 | 是 |
| 3 | 3 | normal | default | — | 25 | — | `god_earth_thick, god_earth_heavy, card_stamina_flat` | — | `god_earth_thick` | 2 → 3 | `god_earth_thick, god_earth_heavy, card_stamina_flat` | 是 | 是 |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（qual）合法 10 张：`god_earth_echo, god_earth_light, god_earth_myriad, god_earth_pillar, god_earth_practice, god_earth_rock, god_earth_sky, god_earth_stone, god_earth_toil, god_earth_train`
- 第 2 批（normal）合法 25 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 0；暂避只记在本趟快照里（``）。

偏好输入回退（构造）：`[&"god_earth_retired", &"god_earth_thick", &"god_earth_thick", &"god_earth_gem", "god_earth_rock", "card_vitality", "god_earth_compress"]` → 保留 `[&"god_earth_thick"]`，提示 `[{ "id": "god_earth_retired", "why": "unknown" }, { "id": "god_earth_thick", "why": "duplicate" }, { "id": "god_earth_gem", "why": "over_limit" }, { "id": "god_earth_rock", "why": "not_normal" }, { "id": "card_vitality", "why": "not_earth_card" }, { "id": "god_earth_compress", "why": "protected" }]`。

### 前置（构造：旧存档的暂避是 `god_earth_compress`，`god_earth_refine` 还要先拿到它）

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | qual | kind | `qual` | 10 | — | `god_earth_rock, god_earth_light, god_earth_pillar` | — | `god_earth_rock` | 0 → 1 | `god_earth_rock, god_earth_light, god_earth_pillar` | 是 | 是 |
| 2 | 2 | normal | paused | `prereq` | 25 | — | `god_earth_strive, god_earth_thick, god_earth_dig` | — | `god_earth_strive` | 1 → 2 | `god_earth_strive, god_earth_thick, god_earth_dig` | 是 | 是 |
| 3 | 3 | normal | paused | `prereq` | 25 | — | `god_earth_thick, god_earth_heavy, card_stamina_flat` | — | `god_earth_thick` | 2 → 3 | `god_earth_thick, god_earth_heavy, card_stamina_flat` | 是 | 是 |
| 4 | 4 | normal | paused | `prereq` | 24 | — | `card_vitality, god_earth_compress, god_earth_vital` | — | `god_earth_compress` | 3 → 4 | `card_vitality, god_earth_compress, god_earth_vital` | 是 | 是 |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（qual）合法 10 张：`god_earth_echo, god_earth_light, god_earth_myriad, god_earth_pillar, god_earth_practice, god_earth_rock, god_earth_sky, god_earth_stone, god_earth_toil, god_earth_train`
- 第 2 批（normal）合法 25 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`
- 第 4 批（normal）合法 24 张：比上一个同类批次少了 `god_earth_thick`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 0；暂避只记在本趟快照里（`god_earth_compress`）。

### 短池（构造：牌表覆盖每次摆 25 张，正好等于合法张数；开局质变位记为已选）

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | normal | paused | `short_pool` | 25 | — | `god_earth_heavy, card_regen, card_vitality, god_earth_tunnel, god_earth_grounded, god_earth_sisyphus, card_rest, god_earth_thick, god_earth_ram, card_hp_flat, god_earth_dig, card_next_search, card_stamina_pct, card_stamina_flat, card_carry, god_earth_compress, card_hp_pct, god_earth_vital, god_earth_strive, god_earth_select, god_earth_camp, god_earth_jade, god_earth_ranges, god_earth_quake, god_earth_gem` | — | `god_earth_compress` | 0 → 1 | `god_earth_heavy, card_regen, card_vitality, god_earth_tunnel, god_earth_grounded, god_earth_sisyphus, card_rest, god_earth_thick, god_earth_ram, card_hp_flat, god_earth_dig, card_next_search, card_stamina_pct, card_stamina_flat, card_carry, god_earth_compress, card_hp_pct, god_earth_vital, god_earth_strive, god_earth_select, god_earth_camp, god_earth_jade, god_earth_ranges, god_earth_quake, god_earth_gem` | 是 | 是 |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（normal）合法 25 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 0；暂避只记在本趟快照里（`god_earth_thick`）。

### 最后一张（构造：本局移除列表里放进其余大地普通牌，只剩 `god_earth_thick`；开局质变位记为已选）

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | normal | paused | `last_earth` | 10 | — | `card_rest, card_hp_flat, god_earth_thick` | — | `card_rest` | 0 → 1 | `card_rest, card_hp_flat, god_earth_thick` | 是 | 是 |
| 2 | 3 | normal | paused | `last_earth` | 10 | — | `card_vitality, card_stamina_pct, god_earth_thick` | — | `card_vitality` | 1 → 2 | `card_vitality, card_stamina_pct, god_earth_thick` | 是 | 是 |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（normal）合法 10 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_thick`

本趟结束：本局移除 `["god_earth_camp", "god_earth_compress", "god_earth_dig", "god_earth_gem", "god_earth_grounded", "god_earth_heavy", "god_earth_jade", "god_earth_quake", "god_earth_ram", "god_earth_ranges", "god_earth_select", "god_earth_sisyphus", "god_earth_strive", "god_earth_tunnel", "god_earth_vital"]`、禁用次数 0、重选已用 0；暂避只记在本趟快照里（`god_earth_thick`）。

### 保底（构造：牌表覆盖 `god_earth_thick` 由 `god_earth_camp` 保底，且已拿 `god_earth_camp`）

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 2 | normal | paused | `guaranteed` | 25 | — | `god_earth_heavy, card_regen, god_earth_thick` | — | `god_earth_heavy` | 0 → 1 | `god_earth_heavy, card_regen, god_earth_thick` | 是 | 是 |
| 2 | 3 | normal | paused | `guaranteed` | 24 | — | `god_earth_strive, god_earth_thick, god_earth_dig` | — | `god_earth_strive` | 1 → 2 | `god_earth_strive, god_earth_thick, god_earth_dig` | 是 | 是 |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（normal）合法 25 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`
- 第 2 批（normal）合法 24 张：比上一个同类批次少了 `god_earth_heavy`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 0；暂避只记在本趟快照里（`god_earth_thick`）。

### 改信（构造：第 3 批之后像神坛一样改奉 `brute`，同一状态的默认原局也一样改）

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | qual | kind | `qual` | 10 | — | `god_earth_rock, god_earth_light, god_earth_pillar` | — | `god_earth_rock` | 0 → 1 | `god_earth_rock, god_earth_light, god_earth_pillar` | 是 | 是 |
| 2 | 2 | normal | applied | — | 25 | `god_earth_thick` | `god_earth_sisyphus, god_earth_strive, god_earth_dig` | — | `god_earth_sisyphus` | 1 → 2 | `god_earth_strive, god_earth_thick, god_earth_dig` | 是 | 否（暂避生效，`god_earth_thick` 不在） |
| 3 | 3 | normal | applied | — | 24 | `god_earth_thick` | `god_earth_strive, god_earth_grounded, card_stamina_flat` | — | `god_earth_strive` | 2 → 3 | `god_earth_thick, god_earth_grounded, card_stamina_flat` | 是 | 否（暂避生效，`god_earth_thick` 不在） |
| 4 | 3 | repick | left_god | — | 10 | — | `god_brute_burn, god_brute_cornered, god_brute_smite` | — | `god_brute_burn` | 3 → 4 | `god_brute_burn, god_brute_cornered, god_brute_smite` | 是 | 是 |
| 5 | 3 | repick | left_god | — | 11 | — | `god_brute_duration, god_brute_regen, god_brute_damage` | — | `god_brute_duration` | 4 → 5 | `god_brute_duration, god_brute_regen, god_brute_damage` | 是 | 是 |
| 6 | 3 | repick | left_god | — | 11 | — | `god_brute_haste, god_brute_exert, god_brute_laurel` | — | `god_brute_haste` | 5 → 6 | `god_brute_haste, god_brute_exert, god_brute_laurel` | 是 | 是 |
| 7 | 4 | normal | left_god | — | 20 | — | `card_stamina_pct, god_brute_damage, god_brute_exert` | — | `card_stamina_pct` | 6 → 7 | `card_stamina_pct, god_brute_damage, god_brute_exert` | 是 | 是 |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（qual）合法 10 张：`god_earth_echo, god_earth_light, god_earth_myriad, god_earth_pillar, god_earth_practice, god_earth_rock, god_earth_sky, god_earth_stone, god_earth_toil, god_earth_train`
- 第 2 批（normal）合法 25 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`
- 第 3 批（normal）合法 24 张：比上一个同类批次少了 `god_earth_sisyphus`
- 第 4 批（repick）合法 10 张：`god_brute_armor, god_brute_blood, god_brute_break, god_brute_burn, god_brute_cornered, god_brute_deathfight, god_brute_eat, god_brute_hate, god_brute_pain, god_brute_smite`
- 第 5 批（repick）合法 11 张：比上一个同类批次多了 `god_brute_damage, god_brute_duration, god_brute_exert, god_brute_haste, god_brute_irate, god_brute_laurel, god_brute_lifesteal, god_brute_linger, god_brute_persist, god_brute_regen, god_brute_sacrifice`，少了 `god_brute_armor, god_brute_blood, god_brute_break, god_brute_burn, god_brute_cornered, god_brute_deathfight, god_brute_eat, god_brute_hate, god_brute_pain, god_brute_smite`
- 第 7 批（normal）合法 20 张：比上一个同类批次多了 `god_brute_damage, god_brute_duration, god_brute_exert, god_brute_haste, god_brute_irate, god_brute_laurel, god_brute_lifesteal, god_brute_linger, god_brute_persist, god_brute_regen, god_brute_sacrifice`，少了 `god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 0；暂避只记在本趟快照里（`god_earth_thick`）。

改信时欠的重选 `[3, { "repick_qual": 1, "repick_base": 2 }]`（质变先、基础牌后）；改信后这一局的神是 `brute`。之后 4 批的类型 / 判定：`repick/left_god, repick/left_god, repick/left_god, normal/left_god`；本趟快照标记离开大地：true。

### 改信补选（构造：奉大地时还欠一次基础牌重选）

| 批 | 级 | 类型 | 判定 | 原因 | 合法张数 | 本批去掉 | 实际发牌 | 重选（前 → 后 · 次数） | 拿了 | 抽牌计数 | 默认原局发牌（重选后） | 计数一致 | 发牌一致 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | repick | kind | `repick` | 16 | — | `god_earth_ranges, god_earth_dig, god_earth_jade` | — | `god_earth_ranges` | 0 → 1 | `god_earth_ranges, god_earth_dig, god_earth_jade` | 是 | 是 |
| 2 | 2 | normal | applied | — | 24 | `god_earth_thick` | `god_earth_strive, god_earth_sisyphus, god_earth_compress` | — | `god_earth_compress` | 1 → 2 | `god_earth_strive, god_earth_thick, god_earth_dig` | 是 | 否（暂避生效，`god_earth_thick` 不在） |

合法集合（每类批次第一次列全，之后只列和上一个同类批次的差别）：

- 第 1 批（repick）合法 16 张：`god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_ranges, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`
- 第 2 批（normal）合法 24 张：`card_carry, card_hp_flat, card_hp_pct, card_next_search, card_regen, card_rest, card_stamina_flat, card_stamina_pct, card_vitality, god_earth_camp, god_earth_compress, god_earth_dig, god_earth_gem, god_earth_grounded, god_earth_heavy, god_earth_jade, god_earth_quake, god_earth_ram, god_earth_select, god_earth_sisyphus, god_earth_strive, god_earth_thick, god_earth_tunnel, god_earth_vital`

本趟结束：本局移除 `[]`、禁用次数 0、重选已用 0；暂避只记在本趟快照里（`god_earth_thick`）。
