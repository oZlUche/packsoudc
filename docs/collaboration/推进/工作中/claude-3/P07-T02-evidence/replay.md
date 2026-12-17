# P07-T02 中文自动重放（--replay --lang=zh）

```text
01 start
   ok  opens free: borrowed sample, the heavy weapon takes it, a day and a night, goal folded, nothing fought
   ok  shows the day / night boundaries and both weapons' strike times
02 try
   ok  goal line opens, no result yet
03 fight_met
   白天少打 6 · 夜里实增 6 · 整场净差 0
   7 秒 陨铁大锤 取回 6：对手掉 80 → 86，实增 6
   met=true gaps=[]
   ok  46 / 80 -> 40 / 86: day lost 6, night added 6, net 0, met
04 again
   ok  again: the same result, nothing carried over
05 recv_a
   白天少打 6 · 夜里实增 6 · 整场净差 0
   7 秒 陨铁大锤 夜里先中：放过，不截走
   8 秒 钟摆刃 取回 6：对手掉 40 → 46，实增 6
   met=true gaps=[]
   ok  the light blade takes it: the maul strikes first that night and leaves it; met
06 fold
   ok  fold: result kept, no verdict
07 unfold
   ok  unfold: verdict back
08 day
   白天少打 6 · 夜里实增 0 · 整场净差 -6
   met=false gaps=["no_night"]
   ok  5 s: ends before night, not met
09 hint_1
   ok  hint 1: night falls at 6, the fight ended before
10 hint_2
   ok  hint 2: what can change = the length; the choice unchanged
11 undo
   ok  undo: a day and a night again, no result
12 guard
   白天少打 5.4 · 夜里实增 0 · 整场净差 -5.4
   7.8 秒 钟摆刃 夜里先中：放过，不截走
   8.4 秒 陨铁大锤 取回 5.4：对手掉 0 → 0，实增 0（被挡下，对手掉的一样）
   met=false gaps=["blocked"]
   ok  night block: received but all blocked, not met
13 guard_hint
   ok  hint 2: the picked hit does not get through
14 guard_long
   白天少打 10.8 · 夜里实增 5.4 · 整场净差 -5.4
   7.8 秒 钟摆刃 夜里先中：放过，不截走
   8.4 秒 陨铁大锤 取回 5.4：对手掉 0 → 0，实增 0（被挡下，对手掉的一样）
   18.9 秒 陨铁大锤 取回 5.4：对手掉 31.5 → 36.9，实增 5.4
   met=true gaps=[]
   ok  two nights: the second night gets through, met
15 drained
   白天少打 5.4 · 夜里实增 0 · 整场净差 -5.4
   met=false gaps=["not_taken"]
   ok  out of stamina: never received, apart from blocked
16 reset
   ok  reset: sample start, no undo, no result
17 back
   ok  back: closed, no result, focus back to the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 17 steps · 0 mismatches
```

# 英文自动重放（--replay --lang=en）

```text
01 start
   ok  opens free: borrowed sample, the heavy weapon takes it, a day and a night, goal folded, nothing fought
   ok  shows the day / night boundaries and both weapons' strike times
02 try
   ok  goal line opens, no result yet
03 fight_met
   Day lost 6 · night really added 6 · net 0
   7 s Meteor Maul took 6 back: the foe lost 80 → 86, really +6
   met=true gaps=[]
   ok  46 / 80 -> 40 / 86: day lost 6, night added 6, net 0, met
04 again
   ok  again: the same result, nothing carried over
05 recv_a
   Day lost 6 · night really added 6 · net 0
   7 s Meteor Maul struck first that night: left it, did not take it
   8 s Pendulum Blade took 6 back: the foe lost 40 → 46, really +6
   met=true gaps=[]
   ok  the light blade takes it: the maul strikes first that night and leaves it; met
06 fold
   ok  fold: result kept, no verdict
07 unfold
   ok  unfold: verdict back
08 day
   Day lost 6 · night really added 0 · net -6
   met=false gaps=["no_night"]
   ok  5 s: ends before night, not met
09 hint_1
   ok  hint 1: night falls at 6, the fight ended before
10 hint_2
   ok  hint 2: what can change = the length; the choice unchanged
11 undo
   ok  undo: a day and a night again, no result
12 guard
   Day lost 5.4 · night really added 0 · net -5.4
   7.8 s Pendulum Blade struck first that night: left it, did not take it
   8.4 s Meteor Maul took 5.4 back: the foe lost 0 → 0, really +0 (blocked: the foe lost the same)
   met=false gaps=["blocked"]
   ok  night block: received but all blocked, not met
13 guard_hint
   ok  hint 2: the picked hit does not get through
14 guard_long
   Day lost 10.8 · night really added 5.4 · net -5.4
   7.8 s Pendulum Blade struck first that night: left it, did not take it
   8.4 s Meteor Maul took 5.4 back: the foe lost 0 → 0, really +0 (blocked: the foe lost the same)
   18.9 s Meteor Maul took 5.4 back: the foe lost 31.5 → 36.9, really +5.4
   met=true gaps=[]
   ok  two nights: the second night gets through, met
15 drained
   Day lost 5.4 · night really added 0 · net -5.4
   met=false gaps=["not_taken"]
   ok  out of stamina: never received, apart from blocked
16 reset
   ok  reset: sample start, no undo, no result
17 back
   ok  back: closed, no result, focus back to the opener
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 17 steps · 0 mismatches
```
