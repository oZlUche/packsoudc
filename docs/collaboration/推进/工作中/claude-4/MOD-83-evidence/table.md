# MOD-83 证据表（tools/mod_83_reserve.gd 输出）

```
# MOD-83 返程失手存份和命中兑现（L2-08 演练 LOOP 图，MOD-69 之上）

## 开关

| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|---|
| return.reserve | MOD-83 | 07P2 | true | ["MOD-19", "MOD-69"] | mod83 (switch + own ledger; the practice keeps its p2 counts) | true |

## 调用点

- bag confirm: the 07P2 row (stored, misses to the next one, redeemed this chapter, frozen) → `Mod83Reserve.look(state, cfg, book)`
- a walking step / a walk (a return may be judged, missed or hit) → `Mod83Reserve.step / walk_to / walk_on(state, cfg, book, ...) (MOD-69 inside)`
- 07S2 one more try / let it be → `Mod83Reserve.again / pass_again(state, cfg, book)`
- a forced encounter is over → `Mod83Reserve.end_encounter(state, cfg, book)`
- chapter end → `Mod83Reserve.next_chapter(state, cfg, book)`
- save / load → `Mod83Run.save / restore`
- 宿主需要：a reserve gate: _miss counts and _hit redeems only when Mod83Reserve.eff(p, cfg).on; until then Mod83Reserve takes the 07P2 row out of picks for the one call and puts it back at the same index（P07ScavengerReturnPractice._miss / _hit check holds(07P2) directly (core/run/faith/p07_scavenger_return_practice.gd)）

## 同种子走 [1, 4, 5, 4, 1, 0, 4, 5, 9, 8, 9]（4、1 落空，5、9 命中）

| 情形 | 存份 | 存 | 兑 | 满 | 命中 | 发现件（不含记路） | 记路件 | 账 | 账 = 原演练 |
|---|---|---|---|---|---|---|---|---|---|
| 开 | 0 | 1 | 1 | 0 | 2 | clay_bowls、dense_basalt、bandage、wild_berry | linen_bolt | miss@4 miss@1 store@1 redeem@5 hit@5 hit@9 | 是 |
| 关 | 0 | 0 | 0 | 0 | 2 | clay_bowls、dense_basalt、bandage、wild_berry | — | ~miss@4 ~miss@1 ~hit@5 ~hit@9 | 是 |
| 先开后关（到 1 后关） | 1 | 1 | 0 | 0 | 2 | clay_bowls、dense_basalt、bandage、wild_berry | — | miss@4 miss@1 store@1 ~hit@5 ~hit@9 | 是 |
| 先关后开（到 1 后开） | 0 | 0 | 0 | 0 | 2 | clay_bowls、dense_basalt、bandage、wild_berry | — | ~miss@4 ~miss@1 hit@5 hit@9 | 是 |
| 未持 | 0 | 0 | 0 | 0 | 2 | clay_bowls、dense_basalt、bandage、wild_berry | — | （空） | 是 |

## 其它情形

- 存满再失手（4 处落空后 8 号命中）：存份 0、存 1、兑 1、满 1、各章兑 {"1":1}；账 miss@9 miss@5 store@5 miss@4 miss@1 store_full@1 redeem@8 hit@8
- 07S2 同点再试：初判落空等再试时账 （空）；再试也空后、1 号不再找后账 miss@4 miss@1 store@1；存份 1、存 1、兑 0、满 0、各章兑 {}
- 无白材料（存 1 后去掉白色工料，5 号命中）：存份 1、存 1、兑 0、满 0、各章兑 {}；账 miss@4 miss@1 store@1 hit@5
- 跨章（构造第 1 章已兑两次）：第 1 章 5 号命中后 存份 1、存 1、兑 0、满 0、各章兑 {"1":2}；第 2 章 4 号命中后 存份 0、存 1、兑 1、满 0、各章兑 {"1":2,"2":1}；账 miss@4 miss@1 store@1 hit@5 redeem@4 hit@4
- 重发与旧戳：同号重发 replay=true、账 miss@4；旧戳 1@7 → stale

账对得上：是
```
