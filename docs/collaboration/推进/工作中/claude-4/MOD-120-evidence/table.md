# MOD-120 散货锁定与换货保留（真实 GameFlow / Market；写锁走原 toggle_market_lock，换货走 MOD-05 宿主）

## 调用点

- 宿主需要：flips whatever is at index i now; a repeated or late click flips it back or locks a different good. The host must call Mod120Lock.set_lock(slot, want, ticket)（GameFlow.toggle_market_lock / Market.toggle_lock）
- 宿主需要：keeps locked rows only inside the new slot count; the preview Mod120Lock.keep_plan lists what is guaranteed before paying（Market.restock）

## 锁、换、解

| 步 | 结果 | 种子 · 次数 · 余额 | 货列 |
|---|---|---|---|
| 开局（1 级） | — | 1 · 0 · 100000 | poison_arrows poison_vial battle_axe bitter_root |
| 锁第 0 格 | locked | 1 · 0 · 100000 | poison_arrows[锁] poison_vial battle_axe bitter_root |
| 锁第 2 格 | locked | 1 · 0 · 100000 | poison_arrows[锁] poison_vial battle_axe[锁] bitter_root |
| 再锁第 0 格（重复） | unchanged | 1 · 0 · 100000 | poison_arrows[锁] poison_vial battle_axe[锁] bitter_root |
| 预演换货 | 保留 [0, 2]，新抽 2 格（不抽不收） | 1 · 0 · 100000 | poison_arrows[锁] poison_vial battle_axe[锁] bitter_root |
| 付费刷新（MOD-05 宿主） | 对照预演：一致 | 2 · 1 · 99960 | poison_arrows[锁] brass_plating battle_axe[锁] gilded_palace_lamp |
| 返营免费换 | 对照预演：一致 | 3 · 0 · 99960 | poison_arrows[锁] gilded_ring battle_axe[锁] bonefang_dagger |
| 用换代前的凭据解第 0 格（同名换代） | mod120:stale | 3 · 0 · 99960 | poison_arrows[锁] gilded_ring battle_axe[锁] bonefang_dagger |
| 解第 2 格 | unlocked | 3 · 0 · 99960 | poison_arrows[锁] gilded_ring battle_axe bonefang_dagger |
| 再解第 2 格（重复） | unchanged | 3 · 0 · 99960 | poison_arrows[锁] gilded_ring battle_axe bonefang_dagger |
| 锁第 1 格后买走（原入口） | 买了 | 3 · 0 · 99510 | poison_arrows[锁] gilded_ring（卖） battle_axe bonefang_dagger |
| 锁已售的第 1 格 | mod120:sold | 3 · 0 · 99510 | poison_arrows[锁] gilded_ring（卖） battle_axe bonefang_dagger |
| 锁第 99 格（越界） | mod120:invalid_slot | 3 · 0 · 99510 | poison_arrows[锁] gilded_ring（卖） battle_axe bonefang_dagger |
| 停集市 camp.market=false 时解第 0 格 | mod120:off:disabled | 3 · 0 · 99510 | poison_arrows[锁] gilded_ring（卖） battle_axe bonefang_dagger |
| 停换货 camp.barter=false 时返营 | 跑没跑：false | 3 · 0 · 99510 | poison_arrows[锁] gilded_ring（卖） battle_axe bonefang_dagger |
| 停换货时买第 0 格 | 买了 | 3 · 0 · 99498 | poison_arrows（卖） gilded_ring（卖） battle_axe bonefang_dagger |

## 摊位缩减（2 级 → 1 级）

| 步 | 结果 | 种子 · 次数 · 余额 | 货列 |
|---|---|---|---|
| 2 级，锁第 0、4 格 | — | 1 · 0 · 100000 | poison_arrows[锁] poison_vial battle_axe bitter_root golden_cicada[锁] thunder_plume |
| 按 1 级预演 | 保留 [0]，丢 ["4(shrunk)"] | 1 · 0 · 100000 | poison_arrows[锁] poison_vial battle_axe bitter_root golden_cicada[锁] thunder_plume |
| 降到 1 级后返营换 | 对照预演：一致 | 2 · 0 · 100000 | poison_arrows[锁] longsword gilded_palace_lamp steel_bow |
