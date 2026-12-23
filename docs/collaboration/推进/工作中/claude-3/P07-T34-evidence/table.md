# P07-T34 `--table` 输出

```

起点目标：[{ "id": 1, "type": "battle", "dist": 1, "why": "", "why_far": "" }, { "id": 5, "type": "event", "dist": 2, "why": "", "why_far": "" }, { "id": 6, "type": "battle", "dist": 2, "why": "", "why_far": "" }, { "id": 8, "type": "search", "dist": 3, "why": "progress", "why_far": "progress" }, { "id": 9, "type": "rest", "dist": 3, "why": "needs_far", "why_far": "" }]
起点出路：[1, 2, 3, 18]

| way | acts | mine | original (no 04P2) | verdict |
|---|---|---|---|---|
| six_nine | [["confirm", 6, false], ["confirm", 9, true], ["step", 3], ["step", 6]] | at 6 | steps 2 | used [6, 9] | time 0 | clock 0 | left 0 | marks 0 | at 6, time 2, clock 2 | met [] |
| nine_six | [["confirm", 9, true], ["confirm", 6, false], ["step", 3], ["step", 6]] | at 6 | steps 2 | used [9, 6] | time 0 | clock 0 | left 0 | marks 0 | at 6, time 2, clock 2 | met [] |
| six_only | [["confirm", 6, false], ["step", 3], ["step", 6]] | at 6 | steps 2 | used [6] | time 1 | clock 1 | left 1 | marks 0 | at 6, time 2, clock 2 | not_yet ["marks", "time"] |
| one_only | [["confirm", 1, false], ["step", 3], ["step", 6]] | at 6 | steps 2 | used [] | time 2 | clock 2 | left 1 | marks 0 | at 6, time 2, clock 2 | not_yet ["marks", "time"] |
| six_back | [["confirm", 6, false], ["step", 2], ["step", 0]] | at 0 | steps 2 | used [6] | time 1 | clock 1 | left 1 | marks 0 | at 0, time 2, clock 2 | not_yet ["where", "marks", "time"] |

A2：每一项是「动作 → 结果」
- 9 号不开远引预览：needs_far；开远引：3 条边
- 1 号（1 条边）改星：at 0 | steps 0 | used [] | time 0 | clock 0 | left 1 | marks 0
- 8 号（动过）确认：progress
- 起点直接走 6 号：no_road；走到原地：stay
- 改 6 后同一次确认再发：replay，动作数 1
- 改 6 后读回：at 0 | steps 0 | used [] | time 0 | clock 0 | left 1 | marks 1
- 改 6 后换章：at 0 | steps 0 | used [] | time 0 | clock 0 | left 2 | marks 0
- 改满两次后再改 5 号：no_uses
- 悔棋样本揭晓：["search"]；保留原类型：at 0 | steps 0 | used [] | time 0 | clock 0 | left 1 | marks 0
- 悔棋样本两张都采用后同路：at 6 | steps 2 | used [6, 9] | time 0 | clock 0 | left 0 | marks 0，compare
- 重开后旧副本回调：stale
```
