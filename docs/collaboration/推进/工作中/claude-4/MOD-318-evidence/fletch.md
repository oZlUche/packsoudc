# MOD-318 休息点削箭：逐捆补充与次数

free_mode 开局，出生点旁的休息点，真实 rest_default 削箭一项。工具：`tools/mod_318_rest_fletching.gd`。

## 正式削箭（原 choose）

| 组 | 禁选 | 箭捆（id 余量 → 明细补后 / 实际） | 地上 | 日志行 | 通知 | used_fletch | 核对 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 空包 | 包里没有没满的箭 | — | 3 | 0 | 0 | false | 无差 |
| 两捆木箭 2/20 + 破甲 14 + 满火箭 | — | arrows 2 → 14 / 14（39.5%，+12）<br>arrows 20 → 29 / 29（27.0%，+9）<br>piercing_arrows 14 → 15 / 15（48.6%，+1）<br>fire_arrows 18 → — / 18 | 3 | 3 | 1 | true | 无差 |
| 只缺 1 | — | arrows 29 → 30 / 30（39.5%，+1） | 3 | 1 | 1 | true | 无差 |
| 全满 | 包里没有没满的箭 | arrows 30 → — / 30<br>fire_arrows 18 → — / 18 | 3 | 0 | 0 | false | 无差 |
| 空捆 0 | — | arrows 0 → 12 / 12（39.5%，+12）<br>arrows 0 → 9 / 9（27.0%，+9） | 3 | 2 | 1 | true | 无差 |

## 直接调原 apply（绕过正式禁选）

| 情形 | 范围 | 明细 | used_fletch 前 → 后 | 日志 | 核对 |
| --- | --- | --- | --- | --- | --- |
| 全满 | 25～50 | nothing_short | false → true | 0 | 无差 |
| 上下限写反 60/10 | 10～60 | arrows 0 → 10（+10） | false → true | 1 | 无差 |
| 没棋盘 | 25～50 | no_board | false → true | 0 | 无差 |
| 0%～0% | 0～0 | arrows 0 → 1（+1） | false → true | 1 | 无差 |
