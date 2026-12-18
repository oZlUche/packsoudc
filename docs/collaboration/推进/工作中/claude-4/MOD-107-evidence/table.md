# MOD-107 集市刷新中断后的账实核对（真实 GameFlow / Market，开关与报价沿用 MOD-99）

## 调用点

- load a save / open the camp → `Mod107Recovery.recover_all(flow, book, save) before any market submit (instead of Mod99Market.settle_pending)`
- player confirms the paid refresh → `Mod107Recovery.pay(flow, cfg99, book, save, ticket, rid) — save mod107 before the original service runs`
- return to camp after a run → `Mod107Recovery.after_run(flow, cfg99, book, save, run_id)`
- save / load (save mod107 with meta) → `Mod107Run.save / restore`
- 宿主需要：treats any seed advance as landed; the host must call Mod107Recovery.recover / recover_all instead（Mod99Market.settle_pending）
- 宿主需要：leave no transaction record; Mod107 writes the op (with the predicted digest) before calling them, and the host must save mod107 first（GameFlow.refresh_market / after_run_market）

## 正常提交（左 = 本层，右 = 原 GameFlow）

| 步 | 本层 | 原服务 | 一样 |
|---|---|---|---|
| 付费换货 r1（40 币） | 过 种子 2 · 次数 1 · 锁 [1] · 余额 99960 · 货列 #80071 | 种子 2 · 次数 1 · 锁 [1] · 余额 99960 · 货列 #80071 | true |
| 副本预算 = 实落 | true | — | — |
| 返营补货 run1 | 过 种子 3 · 次数 0 · 锁 [1] · 余额 99960 · 货列 #6589 | 种子 3 · 次数 0 · 锁 [1] · 余额 99960 · 货列 #6589 | true |
| 同号 r1 / 同趟 run1 再来 | mod107:done / mod107:done | — | true |
| 关补货那趟 run2，开回来再来 | skipped → mod107:skipped | 不抽 | true |

## 中断与矛盾（每行从同一份新存档起；「再交」= 用原请求号、原报价再提交）

| 情形 | MOD-99 settle_pending | 本层 recover | 换号新付费 | 再交 | 再交前后余额 |
|---|---|---|---|---|---|
| 付费后、写结论前断（重读两次） | landed | landed | 可报 | mod107:done | 99960 → 99960 |
| 原服务前断 | dropped | unwritten | 可报 | 过 | 100000 → 99960 |
| 原服务前断，免费补货先发生 | landed | check | 拦（held） | mod107:check | 100000 → 100000 |
| 落账后断，有人买走第 1 格（同种子不同货列） | landed | check | 拦（held） | mod107:check | 99960 → 99960 |
| 落账后断，余额另加 7 | landed | check | 拦（held） | mod107:check | 99967 → 99967 |
| 原服务前断，余额另减 5 | dropped | check | 拦（held） | mod107:check | 99995 → 99995 |

## 旧记录（只有 mod99 的存档）

| 旧条目 | 转成 | 再来 |
|---|---|---|
| 付费 old1 | done | — |
| 关项跳过的趟 runA | skipped | mod107:skipped |
| 未结清 pending old2（没有预期摘要） | check | mod107:check |
