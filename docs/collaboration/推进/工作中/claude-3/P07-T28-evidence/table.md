# P07-T28 `--table` 输出（在 `1ca91c39d` 上）

留点读回（open left 3 countdown 3 → 偷取 → take → tidy_done → slip → round_trip）：{ "got": "c", "inst": 1, "enc": 1, "left": 1, "countdown": 3, "steps": 0, "pos": "E", "carried": ["c"], "stay": true, "stage": "done" }

| way | acts | end | steps | countdown | Wits | encounter | enemy | first item | carried | verdict |
|---|---|---|---|---|---|---|---|---|---|---|
| direct | [["walk", "B"]] | B | 1 | 2 | 1 | 1 | 1 | kept | ["c"] | not_yet ["meet"] |
| detour | [["walk", "A"], ["walk", "E"], ["req", "free"], ["walk", "B"]] | B | 3 | 0 | 1 | 2 | 1 | kept | ["c"] | not_yet ["steps"] |
| again | [["again"], ["req", "free"], ["walk", "B"]] | B | 1 | 2 | 1 | 2 | 1 | kept | ["c"] | met [] |

A2：每一项是「动作序列 → 被拒原因 / 结果」
- again 后未脱身先走 B：[["again"]] → no_stage，ok false，状态未变 true
- 走到 B 后再挑战：[["walk", "B"]] → no_stage，ok false，状态未变 true
- 从 A 直去 B：[["walk", "A"]] → bad，ok false，状态未变 true
- 倒计时为零：[["walk", "A"], ["walk", "E"], ["req", "free"], ["walk", "A"]] → time，ok false，状态未变 true
- 同一次确认再发：[["again"], ["req", "steal"]] → replay，ok false，状态未变 true
- 旧页面上的确认：[["again"]] → stale，ok false，状态未变 true
- 上一次接敌的确认在新遭遇再发：[["again"], ["req", "free"], ["walk", "A"], ["walk", "E"]] → stale，ok false，状态未变 true
- 马库斯没跑掉后走路：[] → no_stage，ok false，状态未变 true
- 再挑战后：第 2 次接敌，本次件数 0、格数 0，同敌下一手 70%，免费脱身行 { "id": "free", "why": "", "cost": 0, "pct": 100 }
- 样本 zero 走「再挑战、免费脱身、走 B」：B | 1 | 2 | 0 | 2 | 1 | kept | ["c"]，判定 { "state": "not_yet", "gaps": ["left"] }
- 样本 drop 走「再挑战、免费脱身、走 B」：B | 1 | 2 | 1 | 2 | 1 | gone | []，判定 { "state": "not_yet", "gaps": ["item"] }
- 换敌后免费脱身走 B：B | 1 | 2 | 1 | 2 | 2 | kept | ["c"]，判定 { "state": "not_yet", "gaps": ["enemy"] }
- 马库斯样本：{ "got": "", "inst": 1, "enc": 1, "left": 3, "countdown": 3, "steps": 0, "pos": "E", "carried": [], "stay": false, "stage": "done" }
