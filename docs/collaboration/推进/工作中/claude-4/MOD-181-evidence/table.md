# MOD-181 旧委托暂缓与放弃（原入口 GameFlow.pause_commission / abandon_commission，Commissions.pause / abandon）

## 调用点

- buttons：commission page: Mod181Run.buttons(id) decides which keys show (story / note: no pause key)
- pause：commission page pause key: Mod181Run.look(id, "pause") then confirm(ticket, rid) instead of GameFlow.pause_commission
- abandon：commission page abandon key: Mod181Run.look(id, "abandon") then confirm(ticket, rid) instead of GameFlow.abandon_commission
- config：camp.commissions (MOD-05 OFF_KEEP): off / non-bool keep these two old-order actions; take / sync / board stay with MOD-05
- save：book rows ride along with the caller's own save (to_dict / from_dict); keyed slot@rid

## 情形

| 情形 | 操作 | 改前 | 委托键 | 清单 | 改后 | 完成次数 | 落盘 | 提交 | 原入口次数 |
|---|---|---|---|---|---|---|---|---|---|
| 普通已接 | pause | taken | on | 可 | paused | 0 | 是 | 通过 | 1 |
| 已暂缓再暂缓 | pause | paused | on | mod181:already_paused | paused | 0 | 否 | mod181:already_paused | 0 |
| 已暂缓放弃 | abandon | paused | on | 可 | （无） | 0 | 是 | 通过 | 1 |
| 完成过两次再接后放弃 | abandon | taken | on | 可 | done | 2 | 是 | 通过 | 1 |
| 剧情 | pause | taken | on | mod181:story | taken | 0 | 否 | mod181:story | 0 |
| 剧情 | abandon | taken | on | mod181:story | taken | 0 | 否 | mod181:story | 0 |
| 办成待领 | abandon | ready | on | mod181:not_held | ready | 0 | 否 | mod181:not_held | 0 |
| 纸条 | pause | taken | on | mod181:note_no_pause | taken | 0 | 否 | mod181:note_no_pause | 0 |
| 纸条 | abandon | taken | on | 可 | （无） | 0 | 是 | 通过 | 1 |

纸条放弃后：栏上 没有，钉位 ["", "", "", "", "", ""]
| 委托键关：旧单 | abandon | taken | off | 可 | （无） | 0 | 是 | 通过 | 1 |

委托键关时新接：这项服务没有开启
