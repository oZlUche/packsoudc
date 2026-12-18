# MOD-96 战后耐久、破损和军功一致提交（MOD-08 真实棋盘与破碎之上）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| items.gear_commit | MOD-96 | true | ["MOD-08"] | mod96 (switch + battle receipts + notices) | true |
| items.* 十项 | MOD-08 | true | — | 交 MOD-08 快照 | — |

## 调用点

- battle starts (after compile) → `Mod96Commit.open(board, battle, spec, type) — keep it with the battle until the result`
- battle result (instead of apply_battle) → `Mod96Commit.commit(board, db, cfg, book, opening, f, applied, send, {ground})`
- after load / on a timer → `Mod96Commit.notify(book, send) — resends only unsent break notices`
- save / load → `Mod96Run.save / restore (+ Mod96Commit.opening_dict while a battle is open)`
- 宿主需要：writes item by item and calls on_broken between writes; no opening snapshot, no notice ledger — the host must call Mod96Commit.commit instead（Mod08ItemHost.apply_battle）
- 宿主需要：no notice of its own; MOD-96 keeps notices battle@uid and sends them after the whole batch（WearModule.shatter）

## 两件同破（精英战胜，两颗晶石各剩 1）

| 件 | 写前 → 写后 | 破碎 | 占位 | 通知 |
|---|---|---|---|---|
| 9102 | 耐久 1 → 0 | board → ale#7 | (1,0) | 1 |
| 9112 | 耐久 1 → 0 | kept | (5,0) | 1 |
| 9104 | 军功 +3 | — | — | 0 |

重发同一场：done，通知调用 0 次。

## 校验失败：本层整批拒 vs 原逐件写

| 情形 | 本层结果 | 本层写后 | 原 MOD-08 写后 |
|---|---|---|---|
| 同名换件（A 换成新 UID 同名件） | uid_gone（9102） | 9102:不在；9112:耐久 2 军功 0；9104:耐久 -1 军功 1 | 9102:不在；9112:耐久 1 军功 0；9104:耐久 -1 军功 4 |
| 末件（B）开战后耐久被改 | charges_changed（9112） | 9102:耐久 2 军功 0；9112:耐久 5 军功 0；9104:耐久 -1 军功 1 | 9102:耐久 1 军功 0；9112:耐久 4 军功 0；9104:耐久 -1 军功 4 |
| 军功牌开战后被加 1 | honor_changed（9104） | 9102:耐久 2 军功 0；9112:耐久 2 军功 0；9104:耐久 -1 军功 2 | 9102:耐久 1 军功 0；9112:耐久 1 军功 0；9104:耐久 -1 军功 5 |

## 分别关

| 开关 | 耐久写 | 军功写 | 破碎 | 通知 |
|---|---|---|---|---|
| 全开 | 2 | 1 | 2 | 2 |
| { "items.wear": false } | 0 | 1 | 0 | 0 |
| { "items.honor": false } | 2 | 0 | 2 | 2 |
| { "items.wear": false, "items.honor": false } | 0 | 0 | 0 | 0 |

## 通知失败重发

- 写完发通知全失败：发出 0，待发 2；重发：发出 2（实物不变 true），再发 0
