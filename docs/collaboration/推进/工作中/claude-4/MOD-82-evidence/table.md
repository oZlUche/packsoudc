# MOD-82 证据表（tools/mod_82_prefer.gd 输出）

```
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

# MOD-82 返程发现的类别偏好（L2-08 演练 LOOP 图，MOD-69 之上）

## 开关

| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|---|
| return.prefer | MOD-82 | 07P1 | true | ["MOD-19", "MOD-69"] | mod82 (switch only; the practice keeps the chosen class) | true |

## 调用点

- bag confirm: the 07P1 class row and the class weights it gives → `Mod82Pref.look(state, cfg) (Mod82Pref.eff)`
- a walking step (a return may be judged and hit) → `Mod82Pref.step(state, cfg, id, opts) (MOD-69 step inside)`
- 07S2 one more try → `Mod82Pref.again(state, cfg)`
- save / load → `Mod82Run.save / restore`
- 宿主需要：a prefer gate: _hit takes prefer from Mod82Pref.eff(p, cfg).prefer; until then Mod82Pref blanks the 07P1 row's prefer for the one call and puts it back（P07ScavengerReturnPractice._hit calls draw_batch(pool, stream, prefer()) with the held 07P1 class (core/run/faith/p07_scavenger_return_practice.gd)）

## 类别权重（品质权重各类 85 / 15 照旧，不随偏好）

| 偏好 | 开关 | 有效偏好 | 原因 | 工料 | 食材 | 药品 | 矿物 |
|---|---|---|---|---|---|---|---|
| craft | 开 | craft | — | 90 | 25 | 15 | 15 |
| craft | 关 | — | disabled | 45 | 25 | 15 | 15 |
| food | 开 | food | — | 45 | 50 | 15 | 15 |
| food | 关 | — | disabled | 45 | 25 | 15 | 15 |
| remedy | 开 | remedy | — | 45 | 25 | 30 | 15 |
| remedy | 关 | — | disabled | 45 | 25 | 15 | 15 |
| ore | 开 | ore | — | 45 | 25 | 15 | 30 |
| ore | 关 | — | disabled | 45 | 25 | 15 | 15 |
| (未持) | 开 | — | not_held | 45 | 25 | 15 | 15 |
| (未持) | 关 | — | not_held | 45 | 25 | 15 | 15 |
| food（食材空池） | 开 | food | — | 45 | — | 15 | 15 |

## 同种子真实命中（偏好食材）

| 情形 | 开关 | 有效偏好 | 命中 | 批次 | 发现件 | = 原 draw_batch | 已选值 |
|---|---|---|---|---|---|---|---|
| 初判（4 → 0 → 4） | 开 | food | 1 | 1 | barbarian_necklace(craft)、wolf_shank(food) | 是 | food |
| 初判（4 → 0 → 4） | 关 | — | 1 | 1 | bandage(remedy)、pine_resin(craft) | 是 | food |
| 初判（4 → 0 → 4） | 未持 | — | 1 | 1 | bandage(remedy)、pine_resin(craft) | 是 | — |
| 07S2 再试 | 开 | food | 1 | 1 | clay_bowls(craft) | 是 | food |
| 07S2 再试 | 关 | — | 1 | 1 | clay_bowls(craft) | 是 | food |
| 07S2 再试 | 未持 | — | 1 | 1 | clay_bowls(craft) | 是 | — |
| 遭遇暂存 | 开 | food | 1 | 1 | barbarian_necklace(craft)、wolf_shank(food) | 是 | food |
| 遭遇暂存 | 关 | — | 1 | 1 | bandage(remedy)、pine_resin(craft) | 是 | food |
| 遭遇暂存 | 未持 | — | 1 | 1 | bandage(remedy)、pine_resin(craft) | 是 | — |
| 读回后下一批（回 1） | 开 | food | 2 | 2 | boar_belly(food) | 是 | food |
| 读回后下一批（回 1） | 关 | — | 2 | 2 | boar_belly(food) | 是 | food |
| 读回后下一批（回 1） | 未持 | — | 2 | 2 | boar_belly(food) | 是 | — |

## 关发现（return.judge）

- 走 4 → 0 → 4：到 4，命中 0，批次 0；有效偏好仍是 food（只是没有判定、没抽）

```
