# MOD-108 战后装备破损与碎片落地（MOD-96 一致提交 + 原 WearModule.shatter，真实背包棋盘与地面）

## 调用点

- battle end (after the opening snapshot of MOD-96) → `Mod108Place.settle(board, db, cfg96, book96, book, opening, f, applied, {ground, show, send}) instead of Mod96Commit.commit`
- break toast / log / ground layer drop animation → `read Mod108Place.row_of(book, battle, uid) — never create items from a notice`
- save / load (save mod108 with mod96) → `Mod108Run.save / restore; on load resend unsent notices with Mod108Place.settle (done → notify only)`
- 宿主需要：rows carry no ground index, no kept-name and no container digest; MOD-108 builds the placement batch from the real board and ground after the commit（Mod96Commit.commit receipt.broken）
- 宿主需要：must read Mod108Place batch rows; a notice never creates or moves an item（break notices (presentation)）

## 情形（晶石 A 碎成竖两格碎片、晶石 B 没写换件；都剩 1 次、都供能）

| 情形 | 安置（场@UID → 结果 碎片 位置 · 改名） | 军功 | 地面件数 | 与 MOD-96 原样同 |
|---|---|---|---|---|
| 满包落地（A 下面一格挡着） | t1@9102 → ground 碎片 9 mod108_shard2 地面第 0 件 · 熄灭的火焰晶石 → 麦酒；t1@9112 → kept 原位(5,0) · 熄灭的火焰晶石 → 破碎的火焰晶石 | { "9104": 3 } | 1 | true |
| 腾一格（不挡） | t2@9102 → board 碎片 26 mod108_shard2 背包(1,0) · 熄灭的火焰晶石 → 麦酒；t2@9112 → kept 原位(5,0) · 熄灭的火焰晶石 → 破碎的火焰晶石 | { "9104": 3 } | 0 | true |
| 挡着 + 地面满（容量 1 已占） | t3@9102 → kept 原位(1,0) · 熄灭的火焰晶石 → 破碎的火焰晶石；t3@9112 → kept 原位(5,0) · 熄灭的火焰晶石 → 破碎的火焰晶石 | { "9104": 3 } | 1 | true |
| 免损背包 | （无破损） | { "9104": 3 } | 0 | true |
| 关耐久 items.wear | （无破损） | { "9104": 3 } | 0 | true |
| 关一致提交 items.gear_commit | mod108:commit_off（交原 MOD-08 逐件写） | — | — | — |

## 通知、重放与退回

| 步 | 结果 | 发出 | 背包地面不变 |
|---|---|---|---|
| 演出关结算 n0 | 过 | 0 | — |
| 演出开回来再读 n0（不追播，留档 2 条 muted） | mod108:done | 0（剩 0） | — |
| 演出开结算 n1、第一条回调失败 | 过 | 1（剩 1） | — |
| 两轮存读后重试 | mod108:done | 1（剩 0） | true |
| 批与读回一致 | true | — | — |
| 写完核对不过（注入） | mod108:check:inject | 0 | true（回执本空 true，事件账空 true） |
| 再结算 | 过 | — | 地面 1 件 |
