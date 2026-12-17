# MOD-48 对照表

`godot --headless --path . --script res://tools/mod_48_escape_menu.gd -- --table`（需 #1856 临时配测在场），退出 0。原因码是内部码，玩家文字仍由原选单与 MOD-26 的文字表给。

## 六种情形 × 两键（action.escape / encounter.chaos_escape）

| 情形 | 逃跑键 | 趁乱键 | 选单（原因或概率、费用） | 没列 |
|---|---|---|---|---|
| 未偷 | 开 | 开 | free 100% · chaos（none） · fight · steal 100% 费 1 | {  } |
| 未偷 | 开 | 关 | free 100% · fight · steal 100% 费 1 | { "chaos": "cfg_off" } |
| 未偷 | 关 | 开 | chaos（none） · fight · steal 100% 费 1 | { "free": "disabled" } |
| 未偷 | 关 | 关 | fight · steal 100% 费 1 | { "free": "disabled", "chaos": "cfg_off" } |
| 已偷余量 1 | 开 | 开 | slip 100% 费 1 · chaos 85% · fight · steal 70% 费 1 | {  } |
| 已偷余量 1 | 开 | 关 | slip 100% 费 1 · fight · steal 70% 费 1 | { "chaos": "cfg_off" } |
| 已偷余量 1 | 关 | 开 | chaos 85% · fight · steal 70% 费 1 | { "slip": "disabled" } |
| 已偷余量 1 | 关 | 关 | fight · steal 70% 费 1 | { "slip": "disabled", "chaos": "cfg_off" } |
| 已偷余量 0 | 开 | 开 | slip（left） 费 1 · chaos 85% · fight · steal（left） 费 1 | {  } |
| 已偷余量 0 | 开 | 关 | slip（left） 费 1 · fight · steal（left） 费 1 | { "chaos": "cfg_off" } |
| 已偷余量 0 | 关 | 开 | chaos 85% · fight · steal（left） 费 1 | { "slip": "disabled" } |
| 已偷余量 0 | 关 | 关 | fight · steal（left） 费 1 | { "slip": "disabled", "chaos": "cfg_off" } |
| 选物中 | 开 | 开 | free（picking） · chaos（busy） · fight（picking） · steal（picking） 费 1 | {  } |
| 选物中 | 开 | 关 | free（picking） · fight（picking） · steal（picking） 费 1 | { "chaos": "cfg_off" } |
| 选物中 | 关 | 开 | chaos（busy） · fight（picking） · steal（picking） 费 1 | { "free": "disabled" } |
| 选物中 | 关 | 关 | fight（picking） · steal（picking） 费 1 | { "free": "disabled", "chaos": "cfg_off" } |
| 强制战斗 | 开 | 开 | free（forced） · chaos（forced） · fight · steal（forced） 费 1 | {  } |
| 强制战斗 | 开 | 关 | free（forced） · fight · steal（forced） 费 1 | { "chaos": "cfg_off" } |
| 强制战斗 | 关 | 开 | chaos（forced） · fight · steal（forced） 费 1 | { "free": "disabled" } |
| 强制战斗 | 关 | 关 | fight · steal（forced） 费 1 | { "free": "disabled", "chaos": "cfg_off" } |
| 其他角色 | 开 | 开 | flee 50% · fight | {  } |
| 其他角色 | 开 | 关 | flee 50% · fight | {  } |
| 其他角色 | 关 | 开 | fight | { "flee": "disabled" } |
| 其他角色 | 关 | 关 | fight | { "flee": "disabled" } |

## 轻装一格带探头 85%：同一张凭据的取样分流

| 种子 | 取样 | 去向 | 演练阶段 | L2-16 判定数 | 本层取样数 |
|---|---|---|---|---|---|
| 222 | 84 | leave | escaped | 1 | 0 |
| 122 | 85 | battle | fight | 1 | 0 |

## 确认前变化（已偷一件后开的单）

| 情形 | 溜走 | 趁乱 |
|---|---|---|
| 再偷一件 | mod48:stale（余量 1→1，判定 0） | mod48:stale（余量 1→1，判定 0） |
| 换敌 | mod48:stale（余量 2→2，判定 0） | mod48:stale（余量 2→2，判定 0） |
| 换章 | mod48:stale（余量 2→2，判定 0） | mod48:stale（余量 2→2，判定 0） |
| 变负重 | mod48:stale（余量 2→2，判定 0） | mod26:stale（余量 2→2，判定 0） |
| 关本项 | disabled（余量 2→2，判定 0） | cfg_off（余量 2→2，判定 0） |
| 原样 | 通过 → leave | 通过 → leave |

## 同号读回与结清

| 走法 | 首次 | 读回重发 | 关键后重发 | 结清 | 读回再结清 |
|---|---|---|---|---|---|
| slip | leave | 重放 余量 0 | 重放 | leave | mod48:settled |
| chaos | leave | 重放 余量 1 | 重放 | leave | mod26:settled |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
