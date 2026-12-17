# P07-T18 --table（Godot 4.7.1，`godot --headless --path . --script res://tools/p07/p07_trial_escape.gd -- --table`）

try 列 = L2-16 真实脱身掷骰（只在确认时出现）：pct roll → go；go 为 L2-16 原名，stay = 脱身成功、敌人留在原地，fight = 失败进战斗。rate 带 (est.) = 选物中，只是预计。

| way | act | refused | enc | kept | cells | weight | row (level) | base | probe | extra time | rate | verdict | gaps | try (pct roll → go) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 两件单格，轻装，不探 | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +0 | 0 | 75 (est.) | picking | busy, two |  |
| 两件单格，轻装，不探 | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +0 | 0 | 75 | not_yet | two |  |
| 两件单格，轻装，不探 | steal #14 |  | 1 | #13 | 1 | 41 | light (0) | 60 | +0 | 0 | 60 (est.) | picking | busy, two, pct |  |
| 两件单格，轻装，不探 | take |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +0 | 0 | 60 | not_yet | pct |  |
| 先探 1，两件单格 | probe 1 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 先探 1，两件单格 | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 先探 1，两件单格 | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 先探 1，两件单格 | steal #14 |  | 1 | #13 | 1 | 41 | light (0) | 60 | +10 | 1 | 70 (est.) | picking | busy, two |  |
| 先探 1，两件单格 | take |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  |  |
| 先探 1，两件单格（换次序） | probe 1 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 先探 1，两件单格（换次序） | steal #14 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 先探 1，两件单格（换次序） | take |  | 1 | #14 | 1 | 41 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 先探 1，两件单格（换次序） | steal #13 |  | 1 | #14 | 1 | 41 | light (0) | 60 | +10 | 1 | 70 (est.) | picking | busy, two |  |
| 先探 1，两件单格（换次序） | take |  | 1 | #14, #13 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  |  |
| 先探 2，两件单格 | probe 2 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 2 | 0 | none | two, time, pct |  |
| 先探 2，两件单格 | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 2 | 85 (est.) | picking | busy, two, time |  |
| 先探 2，两件单格 | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 2 | 85 | not_yet | two, time |  |
| 先探 2，两件单格 | steal #14 |  | 1 | #13 | 1 | 41 | light (0) | 60 | +10 | 2 | 70 (est.) | picking | busy, two, time |  |
| 先探 2，两件单格 | take |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 2 | 70 | not_yet | time |  |
| 先探 3，两件单格 | probe 3 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 3 | 0 | none | two, time, pct |  |
| 先探 3，两件单格 | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 3 | 85 (est.) | picking | busy, two, time |  |
| 先探 3，两件单格 | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 3 | 85 | not_yet | two, time |  |
| 先探 3，两件单格 | steal #14 |  | 1 | #13 | 1 | 41 | light (0) | 60 | +10 | 3 | 70 (est.) | picking | busy, two, time |  |
| 先探 3，两件单格 | take |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 3 | 70 | not_yet | time |  |
| 先探 1，只取一件单格 | probe 1 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 先探 1，只取一件单格 | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 先探 1，只取一件单格 | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 先探 1，单格加短剑 | probe 1 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 先探 1，单格加短剑 | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 先探 1，单格加短剑 | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 先探 1，单格加短剑 | steal #11 |  | 1 | #13 | 1 | 41 | light (0) | 45 | +10 | 1 | 55 (est.) | picking | busy, two, pct |  |
| 先探 1，单格加短剑 | take |  | 1 | #13, #11 | 4 | 50 | light (0) | 45 | +10 | 1 | 55 | not_yet | pct |  |
| 先探 1，两件单格，构造重 58 | probe 1 |  | 1 |  | 0 | 56 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 先探 1，两件单格，构造重 58 | steal #13 |  | 1 |  | 0 | 56 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 先探 1，两件单格，构造重 58 | take |  | 1 | #13 | 1 | 57 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 先探 1，两件单格，构造重 58 | steal #14 |  | 1 | #13 | 1 | 57 | strain (1) | 50 | +10 | 1 | 60 (est.) | picking | busy, two, pct |  |
| 先探 1，两件单格，构造重 58 | take |  | 1 | #13, #14 | 2 | 58 | strain (1) | 50 | +10 | 1 | 60 | not_yet | pct |  |
| 构造重 57，两件单格 | steal #13 |  | 1 |  | 0 | 55 | light (0) | 75 | +0 | 0 | 75 (est.) | picking | busy, two |  |
| 构造重 57，两件单格 | take |  | 1 | #13 | 1 | 56 | light (0) | 75 | +0 | 0 | 75 | not_yet | two |  |
| 构造重 57，两件单格 | steal #14 |  | 1 | #13 | 1 | 56 | light (0) | 60 | +0 | 0 | 60 (est.) | picking | busy, two, pct |  |
| 构造重 57，两件单格 | take |  | 1 | #13, #14 | 2 | 57 | light (0) | 60 | +0 | 0 | 60 | not_yet | pct |  |
| 构造重 76，两件单格 | steal #13 |  | 1 |  | 0 | 74 | strain (1) | 65 | +0 | 0 | 65 (est.) | picking | busy, two, pct |  |
| 构造重 76，两件单格 | take |  | 1 | #13 | 1 | 75 | strain (1) | 65 | +0 | 0 | 65 | not_yet | two, pct |  |
| 构造重 76，两件单格 | steal #14 |  | 1 | #13 | 1 | 75 | strain (1) | 50 | +0 | 0 | 50 (est.) | picking | busy, two, pct |  |
| 构造重 76，两件单格 | take |  | 1 | #13, #14 | 2 | 76 | strain (1) | 50 | +0 | 0 | 50 | not_yet | pct |  |
| 构造重 77，两件单格 | steal #13 |  | 1 |  | 0 | 75 | strain (1) | 65 | +0 | 0 | 65 (est.) | picking | busy, two, pct |  |
| 构造重 77，两件单格 | take |  | 1 | #13 | 1 | 76 | strain (1) | 65 | +0 | 0 | 65 | not_yet | two, pct |  |
| 构造重 77，两件单格 | steal #14 |  | 1 | #13 | 1 | 76 | heavy (2) | 35 | +0 | 0 | 35 (est.) | picking | busy, two, pct |  |
| 构造重 77，两件单格 | take |  | 1 | #13, #14 | 2 | 77 | heavy (2) | 35 | +0 | 0 | 35 | not_yet | pct |  |
| 先探 1，两件，确认（种子首掷 69） | probe 1 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 先探 1，两件，确认（种子首掷 69） | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 先探 1，两件，确认（种子首掷 69） | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 先探 1，两件，确认（种子首掷 69） | steal #14 |  | 1 | #13 | 1 | 41 | light (0) | 60 | +10 | 1 | 70 (est.) | picking | busy, two |  |
| 先探 1，两件，确认（种子首掷 69） | take |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  |  |
| 先探 1，两件，确认（种子首掷 69） | confirm |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  | 70 69 → stay |
| 先探 1，两件，确认（种子首掷 69） | resend |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  | 70 69 → stay |
| 先探 1，两件，确认（种子首掷 69） | read |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  | 70 69 → stay |
| 先探 1，两件，确认（种子首掷 70） | probe 1 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 先探 1，两件，确认（种子首掷 70） | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 先探 1，两件，确认（种子首掷 70） | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 先探 1，两件，确认（种子首掷 70） | steal #14 |  | 1 | #13 | 1 | 41 | light (0) | 60 | +10 | 1 | 70 (est.) | picking | busy, two |  |
| 先探 1，两件，确认（种子首掷 70） | take |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  |  |
| 先探 1，两件，确认（种子首掷 70） | confirm |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  | 70 70 → fight |
| 先探 1，两件后丢一件 | probe 1 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 先探 1，两件后丢一件 | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 先探 1，两件后丢一件 | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 先探 1，两件后丢一件 | steal #14 |  | 1 | #13 | 1 | 41 | light (0) | 60 | +10 | 1 | 70 (est.) | picking | busy, two |  |
| 先探 1，两件后丢一件 | take |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  |  |
| 先探 1，两件后丢一件 | drop #13 |  | 1 | #14 | 2 | 41 | light (0) | 60 | +10 | 1 | 70 | not_yet | two |  |
| 脱身后再次接敌，偷短剑 | probe 1 |  | 1 |  | 0 | 40 | light (0) | 0 | +0 | 1 | 0 | none | two, pct |  |
| 脱身后再次接敌，偷短剑 | steal #13 |  | 1 |  | 0 | 40 | light (0) | 75 | +10 | 1 | 85 (est.) | picking | busy, two |  |
| 脱身后再次接敌，偷短剑 | take |  | 1 | #13 | 1 | 41 | light (0) | 75 | +10 | 1 | 85 | not_yet | two |  |
| 脱身后再次接敌，偷短剑 | steal #14 |  | 1 | #13 | 1 | 41 | light (0) | 60 | +10 | 1 | 70 (est.) | picking | busy, two |  |
| 脱身后再次接敌，偷短剑 | take |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  |  |
| 脱身后再次接敌，偷短剑 | confirm |  | 1 | #13, #14 | 2 | 42 | light (0) | 60 | +10 | 1 | 70 | met |  | 70 54 → stay |
| 脱身后再次接敌，偷短剑 | face |  | 2 |  | 0 | 42 | light (0) | 0 | +0 | 1 | 0 | not_yet | two, pct |  |
| 脱身后再次接敌，偷短剑 | steal #11 |  | 2 |  | 0 | 42 | light (0) | 60 | +10 | 1 | 70 (est.) | picking | busy, two |  |
| 脱身后再次接敌，偷短剑 | take |  | 2 | #11 | 3 | 51 | light (0) | 60 | +10 | 1 | 70 | not_yet | two |  |
退出码 0
