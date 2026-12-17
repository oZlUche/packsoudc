# P07-T03 自动重放（中、英各 19 步）

命令：`godot --headless --path . --script res://tools/p07/p07_trial_brute.gd -- --replay --lang=zh|en`

## zh

```

01 start
   ok  opens free: 8 stacks, a 2 s weapon, the full fight, rage held, goal folded, nothing fought
   ok  shows the rage's numbers and when you strike
02 try
   ok  goal line opens, no result yet
03 fight_met
   第 1 秒得 8 层：即用 4 层到第 5 秒散 · 暂存 4 层第 3 秒进入、第 7 秒散
   2 秒 | 8 层 · 41.6 | 4 层 · 40.8（暂存 4） | -0.8 早段代价
   4 秒 | 8 层 · 41.6 | 8 层 · 41.6 | 0
   6 秒 | 0 层 · 40 | 4 层 · 40.8 | +0.8 晚击受益
   8 秒 | 0 层 · 40 | 0 层 · 40 | 0
   早段代价 0.8 · 晚击受益 0.8 · 整场净差 0
   met=true gaps=[]
   ok  2, 4, 6 s: 8, 8, 0 against 4, 8, 4; met at 6 s
   ok  the early cost and the late gain are marked
04 again
   ok  again: the same result
05 slow
   第 1 秒得 8 层：即用 4 层到第 5 秒散 · 暂存 4 层第 3 秒进入、第 7 秒散
   2.6 秒 | 8 层 · 41.6 | 4 层 · 40.8（暂存 4） | -0.8 早段代价
   5.2 秒 | 0 层 · 40 | 4 层 · 40.8 | +0.8 晚击受益
   7.8 秒 | 0 层 · 40 | 0 层 · 40 | 0
   早段代价 0.8 · 晚击受益 0.8 · 整场净差 0
   met=true gaps=[]
   ok  slow hand: the 5.2 s hit has 0 against 4 stacks; met
06 fold
   ok  fold: result kept, no verdict
07 unfold
   ok  unfold: verdict back
08 early
   第 1 秒得 8 层：即用 4 层到第 5 秒散 · 暂存 4 层第 3 秒进入、第 7 秒散
   2.6 秒 | 8 层 · 41.6 | 4 层 · 40.8（暂存 4） | -0.8 早段代价
   早段代价 0.8 · 晚击受益 0 · 整场净差 -0.8
   met=false gaps=["ended"]
   ok  4.5 s: no late hit, the early cost still shown; not met
09 hint_1
   ok  hint 1: the 8 stacks fade at 5 s, the fight ended first
10 hint_2
   ok  hint 2: per-stack damage, the length can change; the choice unchanged
11 undo
   ok  undo: the full fight again, no result
12 keep
   第 1 秒得 8 层，第 5 秒散（这一战没有压怒）
   2.6 秒 | 8 层 · 41.6 | 8 层 · 41.6 | 0
   5.2 秒 | 0 层 · 40 | 0 层 · 40 | 0
   7.8 秒 | 0 层 · 40 | 0 层 · 40 | 0
   早段代价 0 · 晚击受益 0 · 整场净差 0
   met=false gaps=["not_held"]
   ok  keep as is: the original path, not met
13 keep_hint
   ok  hint 1: the hit that loses its rage on the original path is at 5.2 s
14 odd
   第 1 秒得 5 层：即用 3 层到第 5 秒散 · 暂存 2 层第 3 秒进入、第 7 秒散
   2 秒 | 5 层 · 41 | 3 层 · 40.6（暂存 2） | -0.4 早段代价
   4 秒 | 5 层 · 41 | 5 层 · 41 | 0
   6 秒 | 0 层 · 40 | 2 层 · 40.4 | +0.4 晚击受益
   8 秒 | 0 层 · 40 | 0 层 · 40 | 0
   早段代价 0.4 · 晚击受益 0.4 · 整场净差 0
   met=true gaps=[]
   ok  5 stacks: 3 now, 2 held; met
15 quick
   第 1 秒得 5 层：即用 3 层到第 5 秒散 · 暂存 2 层第 3 秒进入、第 7 秒散
   1 秒 | 0 层 · 40 | 0 层 · 40 | 0
   2 秒 | 5 层 · 41 | 3 层 · 40.6（暂存 2） | -0.4 早段代价
   3 秒 | 5 层 · 41 | 3 层 · 40.6（暂存 2） | -0.4 早段代价
   4 秒 | 5 层 · 41 | 5 层 · 41 | 0
   5 秒 | 5 层 · 41 | 5 层 · 41 | 0
   6 秒 | 0 层 · 40 | 2 层 · 40.4 | +0.4 晚击受益
   7 秒 | 0 层 · 60 | 2 层 · 60.6 | +0.6 晚击受益
   8 秒 | 0 层 · 40 | 0 层 · 40 | 0
   早段代价 0.8 · 晚击受益 1 · 整场净差 +0.2
   met=true gaps=[]
   ok  1 s: hits on the 3 / 5 / 7 s beats use the stacks from before them
16 bare
   第 1 秒得 8 层：即用 4 层到第 5 秒散 · 暂存 4 层第 3 秒进入、第 7 秒散
   2 秒 | 8 层 · 40 | 4 层 · 40（暂存 4） | 0 层数 -4
   4 秒 | 8 层 · 40 | 8 层 · 40 | 0
   6 秒 | 0 层 · 40 | 4 层 · 40 | 0 层数 +4
   8 秒 | 0 层 · 40 | 0 层 · 40 | 0
   早段代价 0 · 晚击受益 0 · 整场净差 0
   met=false gaps=["no_source"]
   ok  no per-stack card: only the stacks move
17 block_slow
   第 1.4 秒得 10 层：即用 5 层到第 5.4 秒散 · 暂存 5 层第 3.4 秒进入、第 7.4 秒散
   2.6 秒 | 10 层 · 42 | 5 层 · 41（暂存 5） | -1 早段代价
   5.2 秒 | 10 层 · 42 | 10 层 · 42 | 0
   7.8 秒 | 0 层 · 40 | 0 层 · 40 | 0
   早段代价 1 · 晚击受益 0 · 整场净差 -1
   met=false gaps=["no_late"]
   ok  gain at 1.4 s, slow hand: no hit between 5.4 and 7.4 s
18 reset
   ok  reset: sample start, no undo, no result
19 back
   ok  back: closed, no result, focus back to the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 19 steps · 0 mismatches
```

## en

```

01 start
   ok  opens free: 8 stacks, a 2 s weapon, the full fight, rage held, goal folded, nothing fought
   ok  shows the rage's numbers and when you strike
02 try
   ok  goal line opens, no result yet
03 fight_met
   8 stacks at 1 s: 4 work now until 5 s · 4 held, in at 3 s, gone at 7 s
   2 s | 8 stacks · 41.6 | 4 stacks · 40.8 (4 held) | -0.8 early cost
   4 s | 8 stacks · 41.6 | 8 stacks · 41.6 | 0
   6 s | 0 stacks · 40 | 4 stacks · 40.8 | +0.8 late gain
   8 s | 0 stacks · 40 | 0 stacks · 40 | 0
   Early cost 0.8 · late gain 0.8 · net 0
   met=true gaps=[]
   ok  2, 4, 6 s: 8, 8, 0 against 4, 8, 4; met at 6 s
   ok  the early cost and the late gain are marked
04 again
   ok  again: the same result
05 slow
   8 stacks at 1 s: 4 work now until 5 s · 4 held, in at 3 s, gone at 7 s
   2.6 s | 8 stacks · 41.6 | 4 stacks · 40.8 (4 held) | -0.8 early cost
   5.2 s | 0 stacks · 40 | 4 stacks · 40.8 | +0.8 late gain
   7.8 s | 0 stacks · 40 | 0 stacks · 40 | 0
   Early cost 0.8 · late gain 0.8 · net 0
   met=true gaps=[]
   ok  slow hand: the 5.2 s hit has 0 against 4 stacks; met
06 fold
   ok  fold: result kept, no verdict
07 unfold
   ok  unfold: verdict back
08 early
   8 stacks at 1 s: 4 work now until 5 s · 4 held, in at 3 s, gone at 7 s
   2.6 s | 8 stacks · 41.6 | 4 stacks · 40.8 (4 held) | -0.8 early cost
   Early cost 0.8 · late gain 0 · net -0.8
   met=false gaps=["ended"]
   ok  4.5 s: no late hit, the early cost still shown; not met
09 hint_1
   ok  hint 1: the 8 stacks fade at 5 s, the fight ended first
10 hint_2
   ok  hint 2: per-stack damage, the length can change; the choice unchanged
11 undo
   ok  undo: the full fight again, no result
12 keep
   8 stacks at 1 s, gone at 5 s (nothing held this fight)
   2.6 s | 8 stacks · 41.6 | 8 stacks · 41.6 | 0
   5.2 s | 0 stacks · 40 | 0 stacks · 40 | 0
   7.8 s | 0 stacks · 40 | 0 stacks · 40 | 0
   Early cost 0 · late gain 0 · net 0
   met=false gaps=["not_held"]
   ok  keep as is: the original path, not met
13 keep_hint
   ok  hint 1: the hit that loses its rage on the original path is at 5.2 s
14 odd
   5 stacks at 1 s: 3 work now until 5 s · 2 held, in at 3 s, gone at 7 s
   2 s | 5 stacks · 41 | 3 stacks · 40.6 (2 held) | -0.4 early cost
   4 s | 5 stacks · 41 | 5 stacks · 41 | 0
   6 s | 0 stacks · 40 | 2 stacks · 40.4 | +0.4 late gain
   8 s | 0 stacks · 40 | 0 stacks · 40 | 0
   Early cost 0.4 · late gain 0.4 · net 0
   met=true gaps=[]
   ok  5 stacks: 3 now, 2 held; met
15 quick
   5 stacks at 1 s: 3 work now until 5 s · 2 held, in at 3 s, gone at 7 s
   1 s | 0 stacks · 40 | 0 stacks · 40 | 0
   2 s | 5 stacks · 41 | 3 stacks · 40.6 (2 held) | -0.4 early cost
   3 s | 5 stacks · 41 | 3 stacks · 40.6 (2 held) | -0.4 early cost
   4 s | 5 stacks · 41 | 5 stacks · 41 | 0
   5 s | 5 stacks · 41 | 5 stacks · 41 | 0
   6 s | 0 stacks · 40 | 2 stacks · 40.4 | +0.4 late gain
   7 s | 0 stacks · 60 | 2 stacks · 60.6 | +0.6 late gain
   8 s | 0 stacks · 40 | 0 stacks · 40 | 0
   Early cost 0.8 · late gain 1 · net +0.2
   met=true gaps=[]
   ok  1 s: hits on the 3 / 5 / 7 s beats use the stacks from before them
16 bare
   8 stacks at 1 s: 4 work now until 5 s · 4 held, in at 3 s, gone at 7 s
   2 s | 8 stacks · 40 | 4 stacks · 40 (4 held) | 0 stacks -4
   4 s | 8 stacks · 40 | 8 stacks · 40 | 0
   6 s | 0 stacks · 40 | 4 stacks · 40 | 0 stacks +4
   8 s | 0 stacks · 40 | 0 stacks · 40 | 0
   Early cost 0 · late gain 0 · net 0
   met=false gaps=["no_source"]
   ok  no per-stack card: only the stacks move
17 block_slow
   10 stacks at 1.4 s: 5 work now until 5.4 s · 5 held, in at 3.4 s, gone at 7.4 s
   2.6 s | 10 stacks · 42 | 5 stacks · 41 (5 held) | -1 early cost
   5.2 s | 10 stacks · 42 | 10 stacks · 42 | 0
   7.8 s | 0 stacks · 40 | 0 stacks · 40 | 0
   Early cost 1 · late gain 0 · net -1
   met=false gaps=["no_late"]
   ok  gain at 1.4 s, slow hand: no hit between 5.4 and 7.4 s
18 reset
   ok  reset: sample start, no undo, no result
19 back
   ok  back: closed, no result, focus back to the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 19 steps · 0 mismatches
```

