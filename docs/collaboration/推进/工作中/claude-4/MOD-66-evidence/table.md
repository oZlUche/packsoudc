# MOD-66 原地再挑战与离点恢复（T28 留点存档：E、余 1、倒计时 3、步数 0、携首件；MOD-30 不在，选单照原版）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| action.rechallenge | MOD-66 | true | ["MOD-30 filters the new encounter\'s actions"] | none; a paid slip, the enemy's hand count, carried items and chances are never touched | true |
| action.escape | MOD-30 | true | [] | MOD-30 | false |
| action.steal | MOD-30 | true | [] | MOD-30 | false |
| action.ambush | MOD-30 | true | [] | MOD-30 | false |
| action.feint | MOD-30 | true | [] | MOD-30 | false |

## 调用点

- the recovery page after a slip / free escape (show Challenge again, the moves, the new encounter's actions) → `Mod66Revisit.page(p, cfg)`
- a confirm on that page (challenge again, walk, an action of the new encounter) → `Mod66Revisit.go(p, cfg, rec, q)`
- save / load → `Mod66Run.save / restore (the practice keeps its own to_dict)`
- 宿主需要：the recovery page asks Mod66Revisit.again_why before showing / sending Challenge again; walk and fight untouched（P07ActionChoicePractice.rechallenge has no switch (core/run/faith/p07_action_choice_practice.gd)）

## 全开（关：无）

恢复页：再挑战 可选；待接 无

| 去向 | 步 | 确认 | 结果 | 位置 | 遭遇 | 敌人 | 敌手序 | 随身 | 余量 | 倒计时 | 步数 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 再挑战 → 免费逃 → B | 1 | again | 确认 | E | 2 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 2 | act free | 确认 | E | 2 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 3 | walk B | 确认 | B | 2 | 1 | 1 | c | 1 | 2 | 1 |
| 直接到 B | 1 | walk B | 确认 | B | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 1 | walk A | 确认 | A | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 2 | walk E | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 3 | act free | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 4 | walk B | 确认 | B | 2 | 1 | 1 | c | 1 | 0 | 3 |

再挑战后新遭遇选单（mod66:mod30_absent）：free、fight、ambush、steal；因开关没列：无

## 关再挑战（关：action.rechallenge）

恢复页：再挑战 不可选（disabled）；待接 无

| 去向 | 步 | 确认 | 结果 | 位置 | 遭遇 | 敌人 | 敌手序 | 随身 | 余量 | 倒计时 | 步数 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 再挑战 → 免费逃 → B | 1 | again | 拒绝：disabled | E | 1 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 2 | act free | 拒绝：not_here | E | 1 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 3 | walk B | 确认 | B | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 直接到 B | 1 | walk B | 确认 | B | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 1 | walk A | 确认 | A | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 2 | walk E | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 3 | act free | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 4 | walk B | 确认 | B | 2 | 1 | 1 | c | 1 | 0 | 3 |

再挑战后新遭遇选单（mod66:mod30_absent）：slip（ended）、fight（ended）、ambush（ended）、steal（ended）；因开关没列：无

## 关逃跑（MOD-30）（关：无）

恢复页：再挑战 可选；待接 { "action.escape": "mod66:mod30_absent" }

| 去向 | 步 | 确认 | 结果 | 位置 | 遭遇 | 敌人 | 敌手序 | 随身 | 余量 | 倒计时 | 步数 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 再挑战 → 免费逃 → B | 1 | again | 确认 | E | 2 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 2 | act free | 确认 | E | 2 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 3 | walk B | 确认 | B | 2 | 1 | 1 | c | 1 | 2 | 1 |
| 直接到 B | 1 | walk B | 确认 | B | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 1 | walk A | 确认 | A | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 2 | walk E | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 3 | act free | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 4 | walk B | 确认 | B | 2 | 1 | 1 | c | 1 | 0 | 3 |

再挑战后新遭遇选单（mod66:mod30_absent）：free、fight、ambush、steal；因开关没列：无

## 禁偷（MOD-30）（关：无）

恢复页：再挑战 可选；待接 { "action.steal": "mod66:mod30_absent" }

| 去向 | 步 | 确认 | 结果 | 位置 | 遭遇 | 敌人 | 敌手序 | 随身 | 余量 | 倒计时 | 步数 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 再挑战 → 免费逃 → B | 1 | again | 确认 | E | 2 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 2 | act free | 确认 | E | 2 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 3 | walk B | 确认 | B | 2 | 1 | 1 | c | 1 | 2 | 1 |
| 直接到 B | 1 | walk B | 确认 | B | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 1 | walk A | 确认 | A | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 2 | walk E | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 3 | act free | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 4 | walk B | 确认 | B | 2 | 1 | 1 | c | 1 | 0 | 3 |

再挑战后新遭遇选单（mod66:mod30_absent）：free、fight、ambush、steal；因开关没列：无

## 再挑战坏值（关：action.rechallenge）

恢复页：再挑战 不可选（invalid）；待接 无

| 去向 | 步 | 确认 | 结果 | 位置 | 遭遇 | 敌人 | 敌手序 | 随身 | 余量 | 倒计时 | 步数 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 再挑战 → 免费逃 → B | 1 | again | 拒绝：invalid | E | 1 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 2 | act free | 拒绝：not_here | E | 1 | 1 | 1 | c | 1 | 3 | 0 |
| 再挑战 → 免费逃 → B | 3 | walk B | 确认 | B | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 直接到 B | 1 | walk B | 确认 | B | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 1 | walk A | 确认 | A | 1 | 1 | 1 | c | 1 | 2 | 1 |
| 绕 A 返回 | 2 | walk E | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 3 | act free | 确认 | E | 2 | 1 | 1 | c | 1 | 1 | 2 |
| 绕 A 返回 | 4 | walk B | 确认 | B | 2 | 1 | 1 | c | 1 | 0 | 3 |

再挑战后新遭遇选单（mod66:mod30_absent）：slip（ended）、fight（ended）、ambush（ended）、steal（ended）；因开关没列：无

## 连按、旧页、换敌、读回（全开）

| 操作 | 结果 | 遭遇 | 步数 |
|---|---|---|---|
| 再挑战 a1 | 确认 | 2 | 0 |
| 连按 a1 | 重放首次回执 | 2 | 0 |
| 旧页再挑战 a2 | 拒绝：stale | 2 | 0 |
| 旧页走 B a3 | 拒绝：stale | 2 | 0 |
| 两次读回后连按 a1 | 重放首次回执 | 2 | 0 |
| 换敌后旧页再挑战 | 拒绝：stale；新页再挑战：不可选（no_stage） | 2 | 0 |

