`godot --headless --path . --script res://tools/mod_418_reaction_scaling.gd -- --table`（Godot 4.7.1），退出 0。

# MOD-418 反应缩放往返

## 通用样例（火冰，6 条效果）
导入：通过；定位 [[0, "amount", "per_stack"], [0, "percent", "n"], [1, "stacks", "n"], [2, "buff.duration_sec", "seconds"], [3, "stacks", "n/2"], [4, "delta", "per_stack"], [5, "amount", "per_stack"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | amount | 不跑 | 2 | 4 | 6 | 10 | 20 | 24 |
| 0 | percent | 不跑 | 1 | 2 | 3 | 4 | 4 | 4 |
| 1 | stacks | 不跑 | 1 | 2 | 3 | 5 | 5 | 5 |
| 2 | buff.duration_sec | 不跑 | 1 | 2 | 3 | 5 | 10 | 10 |
| 3 | stacks | 不跑 | 不跑 | 1 | 1 | 2 | 5 | 6 |
| 4 | delta | 不跑 | 1 | 1 | 2 | 3 | 5 | 6 |
| 5 | amount | 不跑 | -5 | -10 | -15 | -25 | -50 | -60 |
导出写回：`[{"amount":{"per_stack":2.0},"damage_stat":"","percent":{"max":4.0,"stacks":"n"},"type":"deal_damage"},{"buff":"bleed","stacks":{"max":5.0,"stacks":"n"},"type":"apply_status"},{"buff":"deflect","duration_sec":{"max":10.0,"seconds":"n"},"type":"apply_status"},{"buff":"poison","stacks":{"stacks":"n/2"},"type":"apply_status"},{"axis":"attack_speed","delta":{"per_stack":0.5},"type":"shift_axis"},{"amount":{"per_stack":-5.0},"type":"change_resource"}]`

## 通用样例 · 效果倒序
导入：通过；定位 [[0, "amount", "per_stack"], [1, "delta", "per_stack"], [2, "stacks", "n/2"], [3, "buff.duration_sec", "seconds"], [4, "stacks", "n"], [5, "amount", "per_stack"], [5, "percent", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | amount | 不跑 | -5 | -10 | -15 | -25 | -50 | -60 |
| 1 | delta | 不跑 | 1 | 1 | 2 | 3 | 5 | 6 |
| 2 | stacks | 不跑 | 不跑 | 1 | 1 | 2 | 5 | 6 |
| 3 | buff.duration_sec | 不跑 | 1 | 2 | 3 | 5 | 10 | 10 |
| 4 | stacks | 不跑 | 1 | 2 | 3 | 5 | 5 | 5 |
| 5 | amount | 不跑 | 2 | 4 | 6 | 10 | 20 | 24 |
| 5 | percent | 不跑 | 1 | 2 | 3 | 4 | 4 | 4 |
导出写回：`[{"amount":{"per_stack":-5.0},"type":"change_resource"},{"axis":"attack_speed","delta":{"per_stack":0.5},"type":"shift_axis"},{"buff":"poison","stacks":{"stacks":"n/2"},"type":"apply_status"},{"buff":"deflect","duration_sec":{"max":10.0,"seconds":"n"},"type":"apply_status"},{"buff":"bleed","stacks":{"max":5.0,"stacks":"n"},"type":"apply_status"},{"amount":{"per_stack":2.0},"damage_stat":"","percent":{"max":4.0,"stacks":"n"},"type":"deal_damage"}]`

## 实数据 · fire_bleed.json
导入：通过；定位 [[0, "stacks", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | stacks | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"buff":"scorched_blood","stacks":{"stacks":"n"},"type":"apply_status"}]`

## 实数据 · fire_ice.json
导入：通过；定位 [[0, "amount", "per_stack"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | amount | 不跑 | -5 | -10 | -15 | -25 | -50 | -60 |
导出写回：`[{"amount":{"per_stack":-5.0},"resource_key":"armor","target":"OPPONENT","type":"change_resource"}]`

## 实数据 · fire_lightning.json
导入：通过；定位 [[0, "delta", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | delta | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"axis":"attack_speed","delta":{"stacks":"n"},"type":"shift_axis"}]`

## 实数据 · fire_poison.json
导入：通过；定位 [[0, "amount", "per_stack"], [1, "stacks", "n/2"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | amount | 不跑 | 3 | 6 | 9 | 15 | 30 | 36 |
| 1 | stacks | 不跑 | 不跑 | 1 | 1 | 2 | 5 | 6 |
导出写回：`[{"amount":{"per_stack":3.0},"damage_stat":"","damage_type":"fire","type":"deal_damage"},{"buff":"scorch","stacks":{"stacks":"n/2"},"type":"apply_status"}]`

## 实数据 · ice_bleed.json
导入：通过；定位 [[0, "stacks", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | stacks | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"buff":"bleed","stacks":{"stacks":"n"},"type":"guard_status"}]`

## 实数据 · ice_lightning.json
导入：通过；定位 [[0, "delta", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | delta | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"axis":"damage_taken","delta":{"stacks":"n"},"target":"OPPONENT","type":"shift_axis"}]`

## 实数据 · ice_poison.json
导入：通过；定位 [[0, "stacks", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | stacks | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"buff":"poison","stacks":{"stacks":"n"},"type":"guard_status"}]`

## 实数据 · lightning_bleed.json
导入：通过；定位 [[0, "delta", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | delta | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"axis":"crit_chance","delta":{"stacks":"n"},"overflow_to":"crit_damage","type":"shift_axis"}]`

## 实数据 · lightning_poison.json
导入：通过；定位 [[0, "stacks", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | stacks | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"buff":"virulent","stacks":{"stacks":"n"},"type":"apply_status"}]`

## 实数据 · poison_bleed.json
导入：通过；定位 [[0, "stacks", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | stacks | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"buff":"fungal_blood","stacks":{"stacks":"n"},"type":"apply_status"}]`

## 边界 · max 0（参数错配）
导入：通过；定位 [[0, "stacks", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | stacks | 不跑 | 1（独立 不跑） | 2（独立 不跑） | 3（独立 不跑） | 5（独立 不跑） | 10（独立 不跑） | 12（独立 不跑） |
导出写回：`[{"buff":"bleed","stacks":{"max":0.0,"stacks":"n"},"type":"apply_status"}]`

## 边界 · max 写成字串
导入：通过；定位 [[0, "stacks", "n"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | stacks | 不跑 | 1 | 2 | 3 | 5 | 10 | 12 |
导出写回：`[{"buff":"bleed","stacks":{"max":0.0,"stacks":"n"},"type":"apply_status"}]`

## 边界 · per_stack 0
导入：通过；定位 [[0, "amount", "per_stack"]]；独立定位 一致；导出无 scaling 键 是；第二轮导入 通过；两轮定位 同、行 同、数值 同。
| 效果 | 字段 | N=0 | N=1 | N=2 | N=3 | N=5 | N=10 | N=12 |
|---:|---|---|---|---|---|---|---|---|
| 0 | amount | 不跑 | 不跑 | 不跑 | 不跑 | 不跑 | 不跑 | 不跑 |
导出写回：`[{"amount":{"per_stack":0.0},"damage_stat":"","type":"deal_damage"}]`

## 预期拒绝
| 写法 | 报错 |
|---|---|
| `{"buff":"deflect","duration_sec":{"seconds":"n"},"type":"apply_status"}` | effects[0].duration_sec：按 N 秒的得写 max（封顶几秒） |
| `{"amount":{"per_stack":"x"},"damage_stat":"","type":"deal_damage"}` | effects[0].amount：per_stack 得是数（N × 它）；effects[0].amount：应为数字 |
| `{"damage_stat":"","nope":{"per_stack":1.0},"type":"deal_damage"}` | effects[0].nope：未知字段（可用：target, damage_type, amount, damage_stat, per_stack, direct_override, percent_of, percent, percent_of_target, per_target_stack, pure, penetration）；effects[0].nope：这个效果没有叫 nope 的数字 |
| `{"buff":"bleed","duration_sec":{"max":3.0,"seconds":"n"},"type":"apply_status"}` | effects[0].duration_sec：「bleed」可叠层、永续，没有时长可调（085） |
| `{"amount":{"stacks":"2n"},"damage_stat":"","type":"deal_damage"}` | effects[0].amount：应为数字 |
隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对照 一致
