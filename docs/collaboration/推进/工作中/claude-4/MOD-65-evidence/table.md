# MOD-65 先手准备与识破（T23 样例事件 + L2-17 原闪避服务；持 01P1、一份识破；来袭掷 99）

## 开关

| 键 | 默认 | 牌 | 依赖 | 存档 | 原服务在 |
|---|---|---|---|---|---|
| combat.head_start | true | 01P1 | [] | none; held card kept; a fight started keeps its snapshot | true |
| combat.see_through | true | see | [] | none; copies held and insight kept; a fight started keeps its snapshot | true |

## 调用点

- the fight start: freeze held 01P1 / see copies / insight from the pack, snapshot the switches → `Mod65Fight.open(cfg, rec, q)`
- each fight event in order (own hit, foe blow, other loss) → `Mod65Fight.next(rec, fight)`
- the fight end → `Mod65Fight.finish(rec, fight)`
- save / load (also mid-fight) → `Mod65Run.save / restore`
- 宿主需要：the fight host passes head = false / see = 0 while the key is off (Mod65Fight.head_of / see_of); held facts stay（P07AndreusCombosDodge.fresh reads head / see as held; no switch）

## 场景 × 洞察 × 开关

| 场景 | 洞察 | 关 | 先手 | 识破份数 | 各次自主命中加成 | 先手合计 | 识破抵扣 | 实际掉血 | 识破已用 | 洞察后 | 持牌（冻结） |
|---|---|---|---|---|---|---|---|---|---|---|---|
| main | 1 | 无 | 开 | 1 | +3 / +0 | 3 | 6 | 2 | 是 | 1 | 01P1 持 · 识破 1 |
| main | 1 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 6 | 2 | 是 | 1 | 01P1 持 · 识破 1 |
| main | 1 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 8 | 否 | 1 | 01P1 持 · 识破 1 |
| main | 1 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 8 | 否 | 1 | 01P1 持 · 识破 1 |
| main | 2 | 无 | 开 | 1 | +3 / +6 | 9 | 8 | 0 | 是 | 2 | 01P1 持 · 识破 1 |
| main | 2 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 8 | 0 | 是 | 2 | 01P1 持 · 识破 1 |
| main | 2 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 8 | 否 | 2 | 01P1 持 · 识破 1 |
| main | 2 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 8 | 否 | 2 | 01P1 持 · 识破 1 |
| self_loss | 1 | 无 | 开 | 1 | +3 / +0 | 3 | 6 | 3 | 是 | 1 | 01P1 持 · 识破 1 |
| self_loss | 1 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 6 | 3 | 是 | 1 | 01P1 持 · 识破 1 |
| self_loss | 1 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 9 | 否 | 1 | 01P1 持 · 识破 1 |
| self_loss | 1 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 9 | 否 | 1 | 01P1 持 · 识破 1 |
| self_loss | 2 | 无 | 开 | 1 | +3 / +0 | 3 | 8 | 1 | 是 | 2 | 01P1 持 · 识破 1 |
| self_loss | 2 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 8 | 1 | 是 | 2 | 01P1 持 · 识破 1 |
| self_loss | 2 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 9 | 否 | 2 | 01P1 持 · 识破 1 |
| self_loss | 2 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 9 | 否 | 2 | 01P1 持 · 识破 1 |
| prefix | 1 | 无 | 开 | 1 | +0 / +0 | 0 | 6 | 3 | 是 | 1 | 01P1 持 · 识破 1 |
| prefix | 1 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 6 | 3 | 是 | 1 | 01P1 持 · 识破 1 |
| prefix | 1 | combat.see_through | 开 | 0 | +0 / +0 | 0 | 0 | 9 | 否 | 1 | 01P1 持 · 识破 1 |
| prefix | 1 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 9 | 否 | 1 | 01P1 持 · 识破 1 |
| prefix | 2 | 无 | 开 | 1 | +0 / +0 | 0 | 8 | 1 | 是 | 2 | 01P1 持 · 识破 1 |
| prefix | 2 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 8 | 1 | 是 | 2 | 01P1 持 · 识破 1 |
| prefix | 2 | combat.see_through | 开 | 0 | +0 / +0 | 0 | 0 | 9 | 否 | 2 | 01P1 持 · 识破 1 |
| prefix | 2 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 9 | 否 | 2 | 01P1 持 · 识破 1 |
| zero | 1 | 无 | 开 | 1 | +3 / +6 | 9 | 0 | 0 | 否 | 1 | 01P1 持 · 识破 1 |
| zero | 1 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 0 | 0 | 否 | 1 | 01P1 持 · 识破 1 |
| zero | 1 | combat.see_through | 开 | 0 | +3 / +6 | 9 | 0 | 0 | 否 | 1 | 01P1 持 · 识破 1 |
| zero | 1 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 0 | 否 | 1 | 01P1 持 · 识破 1 |
| zero | 2 | 无 | 开 | 1 | +3 / +6 | 9 | 0 | 0 | 否 | 2 | 01P1 持 · 识破 1 |
| zero | 2 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 0 | 0 | 否 | 2 | 01P1 持 · 识破 1 |
| zero | 2 | combat.see_through | 开 | 0 | +3 / +6 | 9 | 0 | 0 | 否 | 2 | 01P1 持 · 识破 1 |
| zero | 2 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 0 | 否 | 2 | 01P1 持 · 识破 1 |
| counter | 1 | 无 | 开 | 1 | +3 / +0 | 3 | 6 | 2 | 是 | 1 | 01P1 持 · 识破 1 |
| counter | 1 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 6 | 2 | 是 | 1 | 01P1 持 · 识破 1 |
| counter | 1 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 8 | 否 | 1 | 01P1 持 · 识破 1 |
| counter | 1 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 8 | 否 | 1 | 01P1 持 · 识破 1 |
| counter | 2 | 无 | 开 | 1 | +3 / +6 | 9 | 8 | 0 | 是 | 2 | 01P1 持 · 识破 1 |
| counter | 2 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 8 | 0 | 是 | 2 | 01P1 持 · 识破 1 |
| counter | 2 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 8 | 否 | 2 | 01P1 持 · 识破 1 |
| counter | 2 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 8 | 否 | 2 | 01P1 持 · 识破 1 |
| miss | 1 | 无 | 开 | 1 | +3 / +0 | 3 | 6 | 2 | 是 | 1 | 01P1 持 · 识破 1 |
| miss | 1 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 6 | 2 | 是 | 1 | 01P1 持 · 识破 1 |
| miss | 1 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 8 | 否 | 1 | 01P1 持 · 识破 1 |
| miss | 1 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 8 | 否 | 1 | 01P1 持 · 识破 1 |
| miss | 2 | 无 | 开 | 1 | +3 / +6 | 9 | 8 | 0 | 是 | 2 | 01P1 持 · 识破 1 |
| miss | 2 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 8 | 0 | 是 | 2 | 01P1 持 · 识破 1 |
| miss | 2 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 8 | 否 | 2 | 01P1 持 · 识破 1 |
| miss | 2 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 8 | 否 | 2 | 01P1 持 · 识破 1 |
| multi | 1 | 无 | 开 | 1 | +3 / +0 | 3 | 6 | 2 | 是 | 1 | 01P1 持 · 识破 1 |
| multi | 1 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 6 | 2 | 是 | 1 | 01P1 持 · 识破 1 |
| multi | 1 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 8 | 否 | 1 | 01P1 持 · 识破 1 |
| multi | 1 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 8 | 否 | 1 | 01P1 持 · 识破 1 |
| multi | 2 | 无 | 开 | 1 | +3 / +6 | 9 | 8 | 0 | 是 | 2 | 01P1 持 · 识破 1 |
| multi | 2 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 8 | 0 | 是 | 2 | 01P1 持 · 识破 1 |
| multi | 2 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 8 | 否 | 2 | 01P1 持 · 识破 1 |
| multi | 2 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 8 | 否 | 2 | 01P1 持 · 识破 1 |
| tail | 1 | 无 | 开 | 1 | +3 / +0 | 3 | 6 | 3 | 是 | 1 | 01P1 持 · 识破 1 |
| tail | 1 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 6 | 3 | 是 | 1 | 01P1 持 · 识破 1 |
| tail | 1 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 9 | 否 | 1 | 01P1 持 · 识破 1 |
| tail | 1 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 9 | 否 | 1 | 01P1 持 · 识破 1 |
| tail | 2 | 无 | 开 | 1 | +3 / +6 | 9 | 8 | 1 | 是 | 2 | 01P1 持 · 识破 1 |
| tail | 2 | combat.head_start | 关 | 1 | +0 / +0 | 0 | 8 | 1 | 是 | 2 | 01P1 持 · 识破 1 |
| tail | 2 | combat.see_through | 开 | 0 | +3 / +0 | 3 | 0 | 9 | 否 | 2 | 01P1 持 · 识破 1 |
| tail | 2 | combat.head_start + combat.see_through | 关 | 0 | +0 / +0 | 0 | 0 | 9 | 否 | 2 | 01P1 持 · 识破 1 |

## 主线逐次账

### 洞察 1 · 关 无

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | +3（第 1 次） | head |  |
| 2 | f1 | hit | 8 | 99 | 6 | 2 | — | see |  |
| 3 | m2 | own | 0 | — | 0 | 0 | — | — |  |

### 洞察 1 · 关 combat.head_start

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | — | — |  |
| 2 | f1 | hit | 8 | 99 | 6 | 2 | — | see |  |
| 3 | m2 | own | 0 | — | 0 | 0 | — | — |  |

### 洞察 1 · 关 combat.see_through

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | +3（第 1 次） | head |  |
| 2 | f1 | hit | 8 | 99 | 0 | 8 | — | roll_miss |  |
| 3 | m2 | own | 0 | — | 0 | 0 | — | — |  |

### 洞察 1 · 关 combat.head_start + combat.see_through

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | — | — |  |
| 2 | f1 | hit | 8 | 99 | 0 | 8 | — | roll_miss |  |
| 3 | m2 | own | 0 | — | 0 | 0 | — | — |  |

### 洞察 2 · 关 无

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | +3（第 1 次） | head |  |
| 2 | f1 | hit | 8 | 99 | 8 | 0 | — | see |  |
| 3 | m2 | own | 0 | — | 0 | 0 | +6（第 2 次） | head |  |

### 洞察 2 · 关 combat.head_start

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | — | — |  |
| 2 | f1 | hit | 8 | 99 | 8 | 0 | — | see |  |
| 3 | m2 | own | 0 | — | 0 | 0 | — | — |  |

### 洞察 2 · 关 combat.see_through

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | +3（第 1 次） | head |  |
| 2 | f1 | hit | 8 | 99 | 0 | 8 | — | roll_miss |  |
| 3 | m2 | own | 0 | — | 0 | 0 | — | — |  |

### 洞察 2 · 关 combat.head_start + combat.see_through

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | — | — |  |
| 2 | f1 | hit | 8 | 99 | 0 | 8 | — | roll_miss |  |
| 3 | m2 | own | 0 | — | 0 | 0 | — | — |  |

## 重复事件（m1、f1 ×2、m2 再送）

| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | m1 | own | 0 | — | 0 | 0 | +3（第 1 次） | head |  |
| 1 | m1 | own | 0 | — | 0 | 0 | +3（第 1 次） | head | 是 |
| 2 | f1 | hit | 8 | 99 | 8 | 0 | — | see |  |
| 2 | f1 | hit | 8 | 99 | 8 | 0 | — | see | 是 |
| 2 | f1 | hit | 8 | 99 | 8 | 0 | — | see | 是 |
| 3 | m2 | own | 0 | — | 0 | 0 | +6（第 2 次） | head |  |
| 3 | m2 | own | 0 | — | 0 | 0 | +6（第 2 次） | head | 是 |

## 中途存读两轮 vs 一次打完（洞察 2）

| 步 | 事件 | 一次打完：抵扣 / 实损 / 加成 | 分步 + 存读：抵扣 / 实损 / 加成 | 一致 |
|---|---|---|---|---|
| 1 | m1 | 0 / 0 / +3 | 0 / 0 / +3 | 是 |
| 2 | f1 | 8 / 0 / +0 | 8 / 0 / +0 | 是 |
| 3 | m2 | 0 / 0 / +6 | 0 / 0 / +6 | 是 |

分步合计：加成 +3 / +6，抵扣 8，掉血 0；一次打完：加成 +3 / +6，抵扣 8，掉血 0。

