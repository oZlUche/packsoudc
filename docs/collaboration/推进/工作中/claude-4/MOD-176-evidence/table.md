# MOD-176 出发简报与正式出发分离（原入口 GameFlow.departure_briefing / show_briefing / close_briefing）

## 调用点

- depart：SetupScreen.depart: Mod176Run.open(chapter, then) instead of departure_briefing + show_briefing (switch depart.briefing; off / none / seen go straight to then)
- close：EventScreen briefing key: Mod176Run.close() instead of GameFlow.close_briefing (stale after slot switch: no seen, no depart, back to source screen)
- config：module settings: depart.briefing (default on; non-bool stops only this item)

## 情形

| 情形 | 弹 | 稿 | 记已读 | 写档 | 出发回报 | 续行次数 | 最后一屏 | 核对 |
|---|---|---|---|---|---|---|---|---|
| 首看 | 是 | briefing_legion | 是 | 是 | true | 1 | MAP | 通过 |
| 重复关闭 | 是 | briefing_legion | 是 | 是 | true | 1 | MAP | 通过 |
| 读回后已读 | 否（seen） | — | 否 | 否 | true | 1 | MAP | 通过 |
| 跳过序章（替代稿） | 是 | briefing_legion_skipped | 是 | 是 | true | 1 | MAP | 通过 |
| 开关关 | 否（off） | — | 否 | 否 | true | 1 | MAP | 通过 |
| 出发失败 | 是 | briefing_legion | 是 | 是 | false | 1 | SETUP | 通过 |
| 写档失败 | 是 | briefing_legion | 是 | 否 | false | 1 | SETUP | 通过 |
| 弹出后切档 | 是 | briefing_legion | 否 | 否 | <null> | 0 | SETUP | stale |
