# MOD-94 证据表（tools/mod_94_layout.gd 输出）

# MOD-94 关借包后直接摆放自有装备（L2-18 布局副本与账户模拟，MOD-32 之上）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| loan.plan | MOD-94 | true | ["MOD-32"] | mod94 (switch + receipts); a trip already set out keeps its issue record | true |
| loan.new / loan.restore | MOD-32 | true | — | 交 Mod32Config | — |

## 调用点

- preparation page opened (a new trip) → `Mod94Layout.open(acc, cfg, book) (empty copy when new loans are off; loans in "off" when the plan is off)`
- the player drops an own bag or an own item on a cell → `Mod94Layout.place(acc, db, book, uid, at, rot, {rid})`
- a layout button (put back, restore, undo...) → `Mod94Layout.lay_step(acc, cfg, db, step, args) (MOD-32)`
- set out → `Mod94Layout.depart(acc, cfg, db) (MOD-32); after that the original trip calls`
- save / load → `Mod94Run.save / restore`
- 宿主需要：fresh(ch, trip, owned, lend, plan): lend = false builds no loan and starts the uid counter after the planned loans; plan = false puts the loans in "off"; until then Mod94Layout builds the empty copy itself（P07LoanLayoutTrip.open always calls P07LoanLayout.fresh, which builds the trip's three loans (core/run/faith/p07_loan_layout*.gd)）
- 宿主需要：a place(acc, db, uid, at, rot) step on the trip; until then Mod94Layout.place does it on the copy with the original checks（P07LoanLayoutTrip.carry places an own item at the first free spot only; own bags only enter by swap_own over a loan）

## 开页（老档）

| 角色 | 开关 | 借件构造 | 板上包 | 卸下栏 | 固定物 UID = 原 | 下一个号 = 原 | 可摆自有包 |
|---|---|---|---|---|---|---|---|
| andreus | 全开 | 1 | A:bag_leather B:bag_small C:bag_small | — | 是 | 是 | 2 |
| andreus | 推荐初摆关 | 1 | — | A B C | 是 | 是 | 2 |
| andreus | 新借关 | 0 | — | — | 是 | 是 | 2 |
| andreus | 都关 | 0 | — | — | 是 | 是 | 2 |
| marcus | 全开 | 1 | A:bag_leather B:bag_long C:bag_long | — | 是 | 是 | 2 |
| marcus | 推荐初摆关 | 1 | — | A B C | 是 | 是 | 2 |
| marcus | 新借关 | 0 | — | — | 是 | 是 | 2 |
| marcus | 都关 | 0 | — | — | 是 | 是 | 2 |
| brutus | 全开 | 1 | A:bag_leather B:bag_leather C:bag_small | — | 是 | 是 | 2 |
| brutus | 推荐初摆关 | 1 | — | A B C | 是 | 是 | 2 |
| brutus | 新借关 | 0 | — | — | 是 | 是 | 2 |
| brutus | 都关 | 0 | — | — | 是 | 是 | 2 |

## 布鲁图斯老档 + 买一只皮包，新借关，逐步直接摆

| 步 | 摆 | 结果 | 原因 | 板上包 | 自有物 | 货架 | 仓库 | 账户号 / 副本号 |
|---|---|---|---|---|---|---|---|---|
| 1 | 9001 → (0, 1) | 成 | — | 1 | 0 | 3 | 4 | 9008 / 536870916 |
| 2 | 9002 → (1, 1) | 拒 | overlap | 1 | 0 | 3 | 4 | 9008 / 536870916 |
| 3 | 9002 → (3, 1)（rid r2） | 成 | — | 2 | 0 | 3 | 4 | 9008 / 536870916 |
| 4 | 9002 → (3, 1)（rid r2） | 重发 | — | 2 | 0 | 3 | 4 | 9008 / 536870916 |
| 5 | 9002 → (6, 1) | 拒 | placed | 2 | 0 | 3 | 4 | 9008 / 536870916 |
| 6 | 9003 → (7, 1) | 拒 | out | 2 | 0 | 3 | 4 | 9008 / 536870916 |
| 7 | 9003 → (6, 1) | 成 | — | 3 | 0 | 3 | 4 | 9008 / 536870916 |
| 8 | 9005 → (0, 1) | 成 | — | 3 | 1 | 3 | 4 | 9008 / 536870916 |
| 9 | 9006 → (0, 1) | 拒 | cant_place | 3 | 1 | 3 | 4 | 9008 / 536870916 |
| 10 | 9006 → (1, 1) | 成 | — | 3 | 2 | 3 | 4 | 9008 / 536870916 |
| 11 | 9007 → (2, 1) | 成 | — | 3 | 3 | 3 | 4 | 9008 / 536870916 |
| 12 | 9004 → (3, 1) | 成 | — | 3 | 4 | 3 | 4 | 9008 / 536870916 |
| 13 | 123 → (4, 1) | 拒 | no_thing | 3 | 4 | 3 | 4 | 9008 / 536870916 |

```
.........
dddeEEFFF
DDDeEEFFF
DDDeEEFFF
.........
.........
```
- 出发：成；借出记录 loans []、left []；货架 0、仓库 0；借件构造 0 次
- 撤离：货架 3、仓库 4、借件收回 0
- 推荐初摆关：放回 A 后出发，借出 1、当场归还 2
