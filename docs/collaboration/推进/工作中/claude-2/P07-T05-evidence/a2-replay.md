# P07-T05 A2 回放全程

可测 `04508c683`，工具窄版选项在 `5fb5c0a75`。命令：`xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_skill.gd -- --replay --lang=<zh|en>`，主窗 1600×900，中字号。每步按真实按键操作；`ok` 行是对窗里文字与状态的核对，缩进行是窗里实际写出的判定、对照表与提示。两次都是 `REPLAY OK · 25 steps · 0 mismatches`，退出码 0。

## zh

```text
STEP 1/25 start
   ok  opens on the rack: the knife first, the sword taking over, stamina 7; marked as practice; nothing fought, goal folded
   ok  four samples, three weapons in each row, the stamina keys; the start facts from the practice
   ok  again, undo and hint off before anything
   ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen
STEP 2/25 try
   ok  the goal line opens; the choice stays; still nothing fought
STEP 3/25 fight7
   判定时刻：1.00 秒（调度器原始时刻）
     | 这一刻，按先后 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑出手，付 5，下次 1.99 秒 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑出手，付 5，下次 1.99 秒 |
     | 剩耐力 | 0 | 0 |
     | 【连击】 | 2 层 | 2 层 |
     | 这一刻出手 | 2 次 | 2 次 |
     两边这一刻走法相同
     还差：耐力 7，两件都付得起，没有谁缺耐
   ok  stamina 7: both strike either way; not met, both can pay
STEP 4/25 hint1
     提示 1/2　这一刻有 7 耐力，匕首要 2、制式短剑要 5，合计 7：付得清
   ok  hint 1: 7 on hand, 2 + 5 = 7: enough together; nothing changed
STEP 5/25 hint2
     提示 1/2　这一刻有 7 耐力，匕首要 2、制式短剑要 5，合计 7：付得清
     提示 2/2　接手的制式短剑单独要 5，有 7：付得起　可以调的：起始耐力
   ok  hint 2: the sword alone can pay; what can be changed is the stamina, no value; no more hints
STEP 6/25 stamina6
   ok  stamina 6: the result and the hints are gone; undo on
STEP 7/25 stamina5
   ok  stamina 5
STEP 8/25 fight5
   判定时刻：1.00 秒（调度器原始时刻）
     | 这一刻，按先后 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑耐力不够，错过出手，下次 1.99 秒 | 匕首让出这一次，不付耐力，下次 2.00 秒 / 制式短剑出手，付 5，下次 2.00 秒 |
     | 剩耐力 | 3 | 0 |
     | 【连击】 | 0 层（断连，清掉 1 层） | 1 层 |
     | 这一刻出手 | 1 次 | 1 次 |
     改变的事件：匕首原样出手付 2、所选让出；制式短剑原样缺耐、所选出手付 5
     代价：匕首这一刻的一击让掉了（伤害 4）；剩耐力 3 → 0
     达成：1.00 秒，匕首让给了制式短剑，制式短剑付 5 耐力出手，【连击】没断，这一刻没有多出手。还可以换一种选法再试。
   ok  1.00 s as is: the knife pays 2, the sword misses (next 1.99); chosen: the knife lets it go (next 2.00), the sword pays 5
   ok  stamina 3 / 0; combo 0 broken (1 cleared) / 1; strikes 1 / 1
   ok  what changed, the cost, done
STEP 9/25 again
   判定时刻：1.00 秒（调度器原始时刻）
     | 这一刻，按先后 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑耐力不够，错过出手，下次 1.99 秒 | 匕首让出这一次，不付耐力，下次 2.00 秒 / 制式短剑出手，付 5，下次 2.00 秒 |
     | 剩耐力 | 3 | 0 |
     | 【连击】 | 0 层（断连，清掉 1 层） | 1 层 |
     | 这一刻出手 | 1 次 | 1 次 |
     改变的事件：匕首原样出手付 2、所选让出；制式短剑原样缺耐、所选出手付 5
     代价：匕首这一刻的一击让掉了（伤害 4）；剩耐力 3 → 0
     达成：1.00 秒，匕首让给了制式短剑，制式短剑付 5 耐力出手，【连击】没断，这一刻没有多出手。还可以换一种选法再试。
   ok  again: the same two fights and the same verdict
STEP 10/25 swap
   ok  the sword first: the two swap; result gone
STEP 11/25 fight_swap
   判定时刻：1.00 秒（调度器原始时刻）
     | 这一刻，按先后 | 制式短剑出手，付 5，下次 2.00 秒 / 匕首耐力不够，错过出手，下次 1.99 秒 | 制式短剑让出这一次，不付耐力，下次 2.00 秒 / 匕首出手，付 2，下次 2.00 秒 |
     | 剩耐力 | 0 | 3 |
     | 【连击】 | 0 层（断连，清掉 1 层） | 1 层 |
     | 这一刻出手 | 1 次 | 1 次 |
     改变的事件：制式短剑原样出手付 5、所选让出；匕首原样缺耐、所选出手付 2
     代价：制式短剑这一刻的一击让掉了（伤害 8）；剩耐力 0 → 3
     达成：1.00 秒，制式短剑让给了匕首，匕首付 2 耐力出手，【连击】没断，这一刻没有多出手。还可以换一种选法再试。
   ok  the sword lets it go, the knife pays 2, 3 left: met too
STEP 12/25 undo
   ok  undo: the knife first again, result gone
STEP 13/25 stamina3
   ok  stamina 3
STEP 14/25 fight3
   判定时刻：1.00 秒（调度器原始时刻）
     | 这一刻，按先后 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑耐力不够，错过出手，下次 1.99 秒 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑耐力不够，错过出手，下次 1.99 秒 |
     | 剩耐力 | 1 | 1 |
     | 【连击】 | 0 层（断连，清掉 1 层） | 0 层（断连，清掉 1 层） |
     | 这一刻出手 | 1 次 | 1 次 |
     两边这一刻走法相同
     还差：耐力 3，制式短剑自己付不起
   ok  stamina 3: the sword cannot pay alone; the fights the same
STEP 15/25 hint3
     提示 1/2　这一刻有 3 耐力，匕首要 2、制式短剑要 5，合计 7：付不清
     提示 1/2　这一刻有 3 耐力，匕首要 2、制式短剑要 5，合计 7：付不清
     提示 2/2　接手的制式短剑单独要 5，有 3：付不起　可以调的：起始耐力
   ok  hints: 3 on hand, 2 + 5 = 7 not enough; the sword alone needs 5, 3 on hand: it cannot; change the stamina
STEP 16/25 third
   ok  the quenched dagger takes over: result and hints gone
STEP 17/25 fight_third
   判定时刻：1.00 秒（调度器原始时刻）
     | 这一刻，按先后 | 匕首出手，付 2，下次 2.00 秒 / 淬火匕首耐力不够，错过出手，下次 1.99 秒 | 匕首让出这一次，不付耐力，下次 2.00 秒 / 淬火匕首出手，付 3，下次 2.00 秒 |
     | 剩耐力 | 1 | 0 |
     | 【连击】 | 0 层（断连，清掉 1 层） | 1 层 |
     | 这一刻出手 | 1 次 | 1 次 |
     改变的事件：匕首原样出手付 2、所选让出；淬火匕首原样缺耐、所选出手付 3
     代价：匕首这一刻的一击让掉了（伤害 4）；剩耐力 1 → 0
     达成：1.00 秒，匕首让给了淬火匕首，淬火匕首付 3 耐力出手，【连击】没断，这一刻没有多出手。还可以换一种选法再试。
   ok  the knife lets it go, the dagger pays 3, 0 left: met
STEP 18/25 late
   ok  the late sample: its own start (knife, sword, 5); the ready times to the scheduler's step
   两件没有在同一刻就绪：匕首 1.0000 秒，制式短剑 1.0001 秒（调度器原始时刻）
     还差：两件没在同一刻就绪
   ok  never at the same instant: 1.0000 and 1.0001 s, no table; not met
STEP 19/25 late_hint
     提示 1/2　调度器里匕首在 1.0000 秒、制式短剑在 1.0001 秒就绪，不是同一刻
     提示 1/2　调度器里匕首在 1.0000 秒、制式短剑在 1.0001 秒就绪，不是同一刻
     提示 2/2　可以调的：带哪两件
   ok  hints: the scheduler's two times; change which two
STEP 20/25 crowd
   ok  all three carried: said
   判定时刻：1.00 秒（调度器原始时刻）
     | 这一刻，按先后 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑耐力不够，错过出手，下次 1.99 秒 / 淬火匕首出手，付 3，下次 2.00 秒 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑耐力不够，错过出手，下次 1.99 秒 / 淬火匕首出手，付 3，下次 2.00 秒 |
     | 剩耐力 | 0 | 0 |
     | 【连击】 | 1 层（断连，清掉 1 层） | 1 层（断连，清掉 1 层） |
     | 这一刻出手 | 2 次 | 2 次 |
     两边这一刻走法相同
     还差：淬火匕首也在这一刻就绪，要耐力
   ok  the dagger is due too: no giving way; three turns in the scheduler's order
STEP 21/25 crowd_hint
     提示 1/2　这一刻还有淬火匕首就绪，也要耐力
   ok  hint 1 names the dagger
STEP 22/25 again_sample
   ok  stamina comes back 5 a second, 2.5 s
   判定时刻：1.00 秒（调度器原始时刻）
     | 这一刻，按先后 | 匕首出手，付 2，下次 2.00 秒 / 制式短剑耐力不够，错过出手，下次 1.99 秒 | 匕首让出这一次，不付耐力，下次 2.00 秒 / 制式短剑出手，付 5，下次 2.00 秒 |
     | 剩耐力 | 3 | 0 |
     | 【连击】 | 0 层（断连，清掉 1 层） | 1 层 |
     | 这一刻出手 | 1 次 | 1 次 |
     改变的事件：匕首原样出手付 2、所选让出；制式短剑原样缺耐、所选出手付 5
     代价：匕首这一刻的一击让掉了（伤害 4）；剩耐力 3 → 0
     2.00 秒 · 两件又同时就绪，不让：这一战已经让过
     达成：1.00 秒，匕首让给了制式短剑，制式短剑付 5 耐力出手，【连击】没断，这一刻没有多出手。还可以换一种选法再试。
   ok  met at 1.00 s; at 2.00 s both due again: already given way, as usual
STEP 23/25 fold
   ok  goal folded: the comparison stays, no verdict, the choice kept
STEP 24/25 reset
   ok  reset: the sample's start, nothing to undo, nothing fought
STEP 25/25 close_window
   ok  back closes the trial and gives the opener its focus back
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 25 steps · 0 mismatches
```

## en

```text
STEP 1/25 start
   ok  opens on the rack: the knife first, the sword taking over, stamina 7; marked as practice; nothing fought, goal folded
   ok  four samples, three weapons in each row, the stamina keys; the start facts from the practice
   ok  again, undo and hint off before anything
   ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen
STEP 2/25 try
   ok  the goal line opens; the choice stays; still nothing fought
STEP 3/25 fight7
   Instant judged: 1.00 s (the scheduler's own time)
     | This instant, in turn | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword strikes, pays 5, next at 1.99 s | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword strikes, pays 5, next at 1.99 s |
     | Stamina left | 0 | 0 |
     | 【Combo】 | 2 | 2 |
     | Strikes now | 2 | 2 |
     Both went the same way at this instant
     Not yet: stamina 7 pays for both, nobody runs short
   ok  stamina 7: both strike either way; not met, both can pay
STEP 4/25 hint1
     Hint 1/2 · At that instant you have 7 stamina, Knife needs 2 and Issue Shortsword needs 5, 7 together: enough
   ok  hint 1: 7 on hand, 2 + 5 = 7: enough together; nothing changed
STEP 5/25 hint2
     Hint 1/2 · At that instant you have 7 stamina, Knife needs 2 and Issue Shortsword needs 5, 7 together: enough
     Hint 2/2 · Issue Shortsword, taking over, needs 5 alone and you have 7: it can pay · What you can change: the starting stamina
   ok  hint 2: the sword alone can pay; what can be changed is the stamina, no value; no more hints
STEP 6/25 stamina6
   ok  stamina 6: the result and the hints are gone; undo on
STEP 7/25 stamina5
   ok  stamina 5
STEP 8/25 fight5
   Instant judged: 1.00 s (the scheduler's own time)
     | This instant, in turn | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword lacks stamina and misses its turn, next at 1.99 s | Knife lets this turn go, pays nothing, next at 2.00 s / Issue Shortsword strikes, pays 5, next at 2.00 s |
     | Stamina left | 3 | 0 |
     | 【Combo】 | 0 (broken, 1 cleared) | 1 |
     | Strikes now | 1 | 1 |
     What changed: Knife struck for 2 as is, let it go as chosen; Issue Shortsword ran short as is, struck for 5 as chosen
     Cost: Knife's strike at this instant is given up (damage 4); stamina left 3 → 0
     Done: at 1.00 s Knife gave way to Issue Shortsword, Issue Shortsword paid 5 stamina and struck, the 【Combo】 held, and no strike more at that instant. You can still try another way.
   ok  1.00 s as is: the knife pays 2, the sword misses (next 1.99); chosen: the knife lets it go (next 2.00), the sword pays 5
   ok  stamina 3 / 0; combo 0 broken (1 cleared) / 1; strikes 1 / 1
   ok  what changed, the cost, done
STEP 9/25 again
   Instant judged: 1.00 s (the scheduler's own time)
     | This instant, in turn | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword lacks stamina and misses its turn, next at 1.99 s | Knife lets this turn go, pays nothing, next at 2.00 s / Issue Shortsword strikes, pays 5, next at 2.00 s |
     | Stamina left | 3 | 0 |
     | 【Combo】 | 0 (broken, 1 cleared) | 1 |
     | Strikes now | 1 | 1 |
     What changed: Knife struck for 2 as is, let it go as chosen; Issue Shortsword ran short as is, struck for 5 as chosen
     Cost: Knife's strike at this instant is given up (damage 4); stamina left 3 → 0
     Done: at 1.00 s Knife gave way to Issue Shortsword, Issue Shortsword paid 5 stamina and struck, the 【Combo】 held, and no strike more at that instant. You can still try another way.
   ok  again: the same two fights and the same verdict
STEP 10/25 swap
   ok  the sword first: the two swap; result gone
STEP 11/25 fight_swap
   Instant judged: 1.00 s (the scheduler's own time)
     | This instant, in turn | Issue Shortsword strikes, pays 5, next at 2.00 s / Knife lacks stamina and misses its turn, next at 1.99 s | Issue Shortsword lets this turn go, pays nothing, next at 2.00 s / Knife strikes, pays 2, next at 2.00 s |
     | Stamina left | 0 | 3 |
     | 【Combo】 | 0 (broken, 1 cleared) | 1 |
     | Strikes now | 1 | 1 |
     What changed: Issue Shortsword struck for 5 as is, let it go as chosen; Knife ran short as is, struck for 2 as chosen
     Cost: Issue Shortsword's strike at this instant is given up (damage 8); stamina left 0 → 3
     Done: at 1.00 s Issue Shortsword gave way to Knife, Knife paid 2 stamina and struck, the 【Combo】 held, and no strike more at that instant. You can still try another way.
   ok  the sword lets it go, the knife pays 2, 3 left: met too
STEP 12/25 undo
   ok  undo: the knife first again, result gone
STEP 13/25 stamina3
   ok  stamina 3
STEP 14/25 fight3
   Instant judged: 1.00 s (the scheduler's own time)
     | This instant, in turn | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword lacks stamina and misses its turn, next at 1.99 s | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword lacks stamina and misses its turn, next at 1.99 s |
     | Stamina left | 1 | 1 |
     | 【Combo】 | 0 (broken, 1 cleared) | 0 (broken, 1 cleared) |
     | Strikes now | 1 | 1 |
     Both went the same way at this instant
     Not yet: stamina 3, Issue Shortsword cannot pay alone
   ok  stamina 3: the sword cannot pay alone; the fights the same
STEP 15/25 hint3
     Hint 1/2 · At that instant you have 3 stamina, Knife needs 2 and Issue Shortsword needs 5, 7 together: not enough
     Hint 1/2 · At that instant you have 3 stamina, Knife needs 2 and Issue Shortsword needs 5, 7 together: not enough
     Hint 2/2 · Issue Shortsword, taking over, needs 5 alone and you have 3: it cannot pay · What you can change: the starting stamina
   ok  hints: 3 on hand, 2 + 5 = 7 not enough; the sword alone needs 5, 3 on hand: it cannot; change the stamina
STEP 16/25 third
   ok  the quenched dagger takes over: result and hints gone
STEP 17/25 fight_third
   Instant judged: 1.00 s (the scheduler's own time)
     | This instant, in turn | Knife strikes, pays 2, next at 2.00 s / Quenched Dagger lacks stamina and misses its turn, next at 1.99 s | Knife lets this turn go, pays nothing, next at 2.00 s / Quenched Dagger strikes, pays 3, next at 2.00 s |
     | Stamina left | 1 | 0 |
     | 【Combo】 | 0 (broken, 1 cleared) | 1 |
     | Strikes now | 1 | 1 |
     What changed: Knife struck for 2 as is, let it go as chosen; Quenched Dagger ran short as is, struck for 3 as chosen
     Cost: Knife's strike at this instant is given up (damage 4); stamina left 1 → 0
     Done: at 1.00 s Knife gave way to Quenched Dagger, Quenched Dagger paid 3 stamina and struck, the 【Combo】 held, and no strike more at that instant. You can still try another way.
   ok  the knife lets it go, the dagger pays 3, 0 left: met
STEP 18/25 late
   ok  the late sample: its own start (knife, sword, 5); the ready times to the scheduler's step
   The two were never due at the same instant: Knife at 1.0000 s, Issue Shortsword at 1.0001 s (the scheduler's own times)
     Not yet: the two were never due at the same instant
   ok  never at the same instant: 1.0000 and 1.0001 s, no table; not met
STEP 19/25 late_hint
     Hint 1/2 · In the scheduler Knife is due at 1.0000 s and Issue Shortsword at 1.0001 s: not the same instant
     Hint 1/2 · In the scheduler Knife is due at 1.0000 s and Issue Shortsword at 1.0001 s: not the same instant
     Hint 2/2 · What you can change: which two you carry
   ok  hints: the scheduler's two times; change which two
STEP 20/25 crowd
   ok  all three carried: said
   Instant judged: 1.00 s (the scheduler's own time)
     | This instant, in turn | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword lacks stamina and misses its turn, next at 1.99 s / Quenched Dagger strikes, pays 3, next at 2.00 s | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword lacks stamina and misses its turn, next at 1.99 s / Quenched Dagger strikes, pays 3, next at 2.00 s |
     | Stamina left | 0 | 0 |
     | 【Combo】 | 1 (broken, 1 cleared) | 1 (broken, 1 cleared) |
     | Strikes now | 2 | 2 |
     Both went the same way at this instant
     Not yet: Quenched Dagger is due at that instant too and wants stamina
   ok  the dagger is due too: no giving way; three turns in the scheduler's order
STEP 21/25 crowd_hint
     Hint 1/2 · At that instant Quenched Dagger is due too and wants stamina
   ok  hint 1 names the dagger
STEP 22/25 again_sample
   ok  stamina comes back 5 a second, 2.5 s
   Instant judged: 1.00 s (the scheduler's own time)
     | This instant, in turn | Knife strikes, pays 2, next at 2.00 s / Issue Shortsword lacks stamina and misses its turn, next at 1.99 s | Knife lets this turn go, pays nothing, next at 2.00 s / Issue Shortsword strikes, pays 5, next at 2.00 s |
     | Stamina left | 3 | 0 |
     | 【Combo】 | 0 (broken, 1 cleared) | 1 |
     | Strikes now | 1 | 1 |
     What changed: Knife struck for 2 as is, let it go as chosen; Issue Shortsword ran short as is, struck for 5 as chosen
     Cost: Knife's strike at this instant is given up (damage 4); stamina left 3 → 0
     2.00 s · both due together again, no giving way: already given way this fight
     Done: at 1.00 s Knife gave way to Issue Shortsword, Issue Shortsword paid 5 stamina and struck, the 【Combo】 held, and no strike more at that instant. You can still try another way.
   ok  met at 1.00 s; at 2.00 s both due again: already given way, as usual
STEP 23/25 fold
   ok  goal folded: the comparison stays, no verdict, the choice kept
STEP 24/25 reset
   ok  reset: the sample's start, nothing to undo, nothing fought
STEP 25/25 close_window
   ok  back closes the trial and gives the opener its focus back
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 25 steps · 0 mismatches
```
