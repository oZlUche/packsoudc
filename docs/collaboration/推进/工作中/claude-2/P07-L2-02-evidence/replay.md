# P07-L2-02 重放记录（代码 ee903d303）

命令：`godot --headless --path . --script res://tools/p07/p07_sun_carry.gd -- --replay --lang=zh|en`，两种语言均 EXIT 0、13 步 0 处不符；截图用同一重放加 `--shot=<dir>`，中英 × 小中大 6 次均 EXIT 0。

## zh

```
STEP 1/13 start
   ok  opens at one weapon, the plain foe, marked as practice; receiver the only weapon, the choice to give
   ok  two groups, four samples, one receiver, two choices
STEP 2/13 pair_a1
   ok  two weapons: the borrowed 40 / 80 first, receiver the heavier one, marked as borrowed
   keep: dealt 808 · 打满 24.0 秒
   carry: dealt 808 · 打满 24.0 秒
     2.0 秒 · 钟摆刃 白昼让出 6（46 → 40）；对手少掉 6
     7.0 秒 · 陨铁大锤 夜里拿到 6（80 → 86）；对手多掉 6
     13.1 秒 · 陨铁大锤 白昼让出 12（92 → 80）；对手少掉 12
     19.2 秒 · 钟摆刃 夜里先打中，没有截走
     20.1 秒 · 陨铁大锤 夜里拿到 12（80 → 92）；对手多掉 12
   白昼一共少打 18，夜里多打 18：打平 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 本次演练满足发现条件：夜里那一下因为这一笔真的多打了 18
   ok  day's first hit: as is 46, carried 40
   ok  receiver's first night hit: as is 80, carried 86
   ok  equal defense: no total made up (808 both ways), said as even
   ok  found, same strikes and draws
STEP 3/13 a1_recv_a
   keep: dealt 808 · 打满 24.0 秒
   carry: dealt 808 · 打满 24.0 秒
     2.0 秒 · 钟摆刃 白昼让出 6（46 → 40）；对手少掉 6
     7.0 秒 · 陨铁大锤 夜里先打中，没有截走
     8.0 秒 · 钟摆刃 夜里拿到 6（40 → 46）；对手多掉 6
     13.1 秒 · 陨铁大锤 白昼让出 12（92 → 80）；对手少掉 12
     19.2 秒 · 钟摆刃 夜里拿到 12（40 → 52）；对手多掉 12
   白昼一共少打 18，夜里多打 18：打平 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 本次演练满足发现条件：夜里那一下因为这一笔真的多打了 18
   ok  the other weapon hits first at night and does not take it
   ok  the light weapon takes it at night: 40 → 46
   ok  same strikes and draws
STEP 4/13 a1_keep
   ok  the choice clears the fight
   keep: dealt 808 · 打满 24.0 秒
   carry: dealt 808 · 打满 24.0 秒
     2.0 秒 · 钟摆刃 白昼让出 6（46 → 40）；对手少掉 6
     7.0 秒 · 陨铁大锤 夜里先打中，没有截走
     8.0 秒 · 钟摆刃 夜里拿到 6（40 → 46）；对手多掉 6
     13.1 秒 · 陨铁大锤 白昼让出 12（92 → 80）；对手少掉 12
     19.2 秒 · 钟摆刃 夜里拿到 12（40 → 52）；对手多掉 12
   白昼一共少打 18，夜里多打 18：打平 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 本次演练满足发现条件：夜里那一下因为这一笔真的多打了 18
   ok  keep as is: said, and the as-is column marked as the choice
STEP 5/13 p_short
   keep: dealt 170 · 5.2 秒倒下
   carry: dealt 170 · 5.6 秒倒下
     2.6 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     5.6 秒 · 战斗结束，5.4 没用上
   白昼一共少打 5.4，夜里多打 0：净少 5.4 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 让出的没用上：不满足发现条件
   ok  over by day: what was given went unused at the fight's end
   ok  carried, the foe fell later (5.6 s against 5.2 s)
STEP 6/13 p_block
   keep: dealt 468.7 · 打满 24.0 秒
   carry: dealt 472.7 · 打满 24.0 秒
     2.6 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 3.4
     7.8 秒 · 钟摆刃 夜里先打中，没有截走
     8.4 秒 · 陨铁大锤 夜里拿到 5.4（77 → 82.4）；对手多掉 5.4
     12.3 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 3.4
     18.9 秒 · 陨铁大锤 夜里拿到 5.4（115.5 → 120.9），这一下暴击；对手多掉 5.4
   白昼一共少打 6.8，夜里多打 10.8：净多 4 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 本次演练满足发现条件：夜里那一下因为这一笔真的多打了 10.8
   ok  flat block: one fixed amount clears the block better at night (4 more in all)
STEP 7/13 p_guard
   ok  the foe's block by day and at night shown
   keep: dealt 529.7 · 打满 24.0 秒
   carry: dealt 524.3 · 打满 24.0 秒
     2.6 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     7.8 秒 · 钟摆刃 夜里先打中，没有截走
     8.4 秒 · 陨铁大锤 夜里拿到 5.4（77 → 82.4）；被挡下，对手掉的一样
     12.3 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     18.9 秒 · 陨铁大锤 夜里拿到 5.4（115.5 → 120.9），这一下暴击；对手多掉 5.4
   白昼一共少打 10.8，夜里多打 5.4：净少 5.4 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 本次演练满足发现条件：夜里那一下因为这一笔真的多打了 5.4
   ok  higher block at night: less in all (5.4), said honestly
STEP 8/13 single
   ok  back to one weapon: the plain foe, the only receiver, the choice to give
   keep: dealt 371.7 · 打满 24.0 秒
   carry: dealt 371.7 · 打满 24.0 秒
     2.6 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     7.8 秒 · 钟摆刃 夜里拿到 5.4（36 → 41.4）；对手多掉 5.4
     12.3 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     20.1 秒 · 钟摆刃 夜里拿到 5.4（36 → 41.4）；对手多掉 5.4
   白昼一共少打 10.8，夜里多打 10.8：打平 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 本次演练满足发现条件：夜里那一下因为这一笔真的多打了 10.8
   ok  one weapon, plain foe: given by day, taken at night, even
STEP 9/13 s_short
   keep: dealt 80 · 5.2 秒倒下
   carry: dealt 80 · 7.8 秒倒下
     2.6 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     7.8 秒 · 钟摆刃 夜里拿到 5.4（36 → 41.4）；这一下对手照样倒下，掉的一样
   白昼一共少打 5.4，夜里多打 0：净少 5.4 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 拿到了，可那一下对手照样倒下，没多掉：不满足发现条件
   ok  could end by day: carried, the foe falls only at night (7.8 s against 5.2 s)
   ok  taken on the hit that fells it anyway: said as such, not as blocked
STEP 10/13 s_guard
   keep: dealt 192.7 · 打满 24.0 秒
   carry: dealt 181.9 · 打满 24.0 秒
     2.6 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     7.8 秒 · 钟摆刃 夜里拿到 5.4（36 → 41.4）；被挡下，对手掉的一样
     12.3 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     20.1 秒 · 钟摆刃 夜里拿到 5.4（36 → 41.4）；被挡下，对手掉的一样
   白昼一共少打 10.8，夜里多打 0：净少 10.8 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 拿到了，可被挡下，对手没多掉：不满足发现条件
   ok  taken at night but blocked: the foe lost the same, not a discovery
   ok  what the day lost is still counted (10.8)
STEP 11/13 s_drained
   ok  your stamina shown
   keep: dealt 118.8 · 打满 24.0 秒
   carry: dealt 113.4 · 打满 24.0 秒
     2.6 秒 · 钟摆刃 白昼让出 5.4（41.4 → 36）；对手少掉 5.4
     12.0 秒 · 又到白昼，5.4 没用上：夜里它一直停手
   白昼一共少打 5.4，夜里多打 0：净少 5.4 · 两场的出手时刻、随机抽取都一样；黑夜急速 +15% 没变 · 让出的没用上：不满足发现条件
   ok  out of stamina: it never struck that night, lost when the day came again
STEP 12/13 restart
   ok  start over: nothing fought, the receiver and the choice back to the first ones
STEP 13/13 close_window
   ok  back closes the practice
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (48 before, nothing written or added)
REPLAY OK · 13 steps · 0 mismatches
```

## en

```
STEP 1/13 start
   ok  opens at one weapon, the plain foe, marked as practice; receiver the only weapon, the choice to give
   ok  two groups, four samples, one receiver, two choices
STEP 2/13 pair_a1
   ok  two weapons: the borrowed 40 / 80 first, receiver the heavier one, marked as borrowed
   keep: dealt 808 · full 24.0 s
   carry: dealt 808 · full 24.0 s
     2.0 s · Pendulum Blade gives up 6 by day (46 → 40); the foe lost 6 less
     7.0 s · Meteor Maul takes 6 at night (80 → 86); the foe lost 6 more
     13.1 s · Meteor Maul gives up 12 by day (92 → 80); the foe lost 12 less
     19.2 s · Pendulum Blade hit first at night and did not take it
     20.1 s · Meteor Maul takes 12 at night (80 → 92); the foe lost 12 more
   18 less by day, 18 more at night: even · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · This practice meets the discovery condition: that night hit really did 18 more because of it
   ok  day's first hit: as is 46, carried 40
   ok  receiver's first night hit: as is 80, carried 86
   ok  equal defense: no total made up (808 both ways), said as even
   ok  found, same strikes and draws
STEP 3/13 a1_recv_a
   keep: dealt 808 · full 24.0 s
   carry: dealt 808 · full 24.0 s
     2.0 s · Pendulum Blade gives up 6 by day (46 → 40); the foe lost 6 less
     7.0 s · Meteor Maul hit first at night and did not take it
     8.0 s · Pendulum Blade takes 6 at night (40 → 46); the foe lost 6 more
     13.1 s · Meteor Maul gives up 12 by day (92 → 80); the foe lost 12 less
     19.2 s · Pendulum Blade takes 12 at night (40 → 52); the foe lost 12 more
   18 less by day, 18 more at night: even · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · This practice meets the discovery condition: that night hit really did 18 more because of it
   ok  the other weapon hits first at night and does not take it
   ok  the light weapon takes it at night: 40 → 46
   ok  same strikes and draws
STEP 4/13 a1_keep
   ok  the choice clears the fight
   keep: dealt 808 · full 24.0 s
   carry: dealt 808 · full 24.0 s
     2.0 s · Pendulum Blade gives up 6 by day (46 → 40); the foe lost 6 less
     7.0 s · Meteor Maul hit first at night and did not take it
     8.0 s · Pendulum Blade takes 6 at night (40 → 46); the foe lost 6 more
     13.1 s · Meteor Maul gives up 12 by day (92 → 80); the foe lost 12 less
     19.2 s · Pendulum Blade takes 12 at night (40 → 52); the foe lost 12 more
   18 less by day, 18 more at night: even · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · This practice meets the discovery condition: that night hit really did 18 more because of it
   ok  keep as is: said, and the as-is column marked as the choice
STEP 5/13 p_short
   keep: dealt 170 · down at 5.2 s
   carry: dealt 170 · down at 5.6 s
     2.6 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     5.6 s · the fight ended, 5.4 unused
   5.4 less by day, 0 more at night: 5.4 less in all · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · What was given went unused. The discovery condition is not met
   ok  over by day: what was given went unused at the fight's end
   ok  carried, the foe fell later (5.6 s against 5.2 s)
STEP 6/13 p_block
   keep: dealt 468.7 · full 24.0 s
   carry: dealt 472.7 · full 24.0 s
     2.6 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 3.4 less
     7.8 s · Pendulum Blade hit first at night and did not take it
     8.4 s · Meteor Maul takes 5.4 at night (77 → 82.4); the foe lost 5.4 more
     12.3 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 3.4 less
     18.9 s · Meteor Maul takes 5.4 at night (115.5 → 120.9), a crit; the foe lost 5.4 more
   6.8 less by day, 10.8 more at night: 4 more in all · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · This practice meets the discovery condition: that night hit really did 10.8 more because of it
   ok  flat block: one fixed amount clears the block better at night (4 more in all)
STEP 7/13 p_guard
   ok  the foe's block by day and at night shown
   keep: dealt 529.7 · full 24.0 s
   carry: dealt 524.3 · full 24.0 s
     2.6 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     7.8 s · Pendulum Blade hit first at night and did not take it
     8.4 s · Meteor Maul takes 5.4 at night (77 → 82.4); blocked: the foe lost the same
     12.3 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     18.9 s · Meteor Maul takes 5.4 at night (115.5 → 120.9), a crit; the foe lost 5.4 more
   10.8 less by day, 5.4 more at night: 5.4 less in all · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · This practice meets the discovery condition: that night hit really did 5.4 more because of it
   ok  higher block at night: less in all (5.4), said honestly
STEP 8/13 single
   ok  back to one weapon: the plain foe, the only receiver, the choice to give
   keep: dealt 371.7 · full 24.0 s
   carry: dealt 371.7 · full 24.0 s
     2.6 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     7.8 s · Pendulum Blade takes 5.4 at night (36 → 41.4); the foe lost 5.4 more
     12.3 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     20.1 s · Pendulum Blade takes 5.4 at night (36 → 41.4); the foe lost 5.4 more
   10.8 less by day, 10.8 more at night: even · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · This practice meets the discovery condition: that night hit really did 10.8 more because of it
   ok  one weapon, plain foe: given by day, taken at night, even
STEP 9/13 s_short
   keep: dealt 80 · down at 5.2 s
   carry: dealt 80 · down at 7.8 s
     2.6 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     7.8 s · Pendulum Blade takes 5.4 at night (36 → 41.4); the foe fell to this hit either way and lost the same
   5.4 less by day, 0 more at night: 5.4 less in all · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · Taken, but the foe fell to that hit either way and lost nothing more. The discovery condition is not met
   ok  could end by day: carried, the foe falls only at night (7.8 s against 5.2 s)
   ok  taken on the hit that fells it anyway: said as such, not as blocked
STEP 10/13 s_guard
   keep: dealt 192.7 · full 24.0 s
   carry: dealt 181.9 · full 24.0 s
     2.6 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     7.8 s · Pendulum Blade takes 5.4 at night (36 → 41.4); blocked: the foe lost the same
     12.3 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     20.1 s · Pendulum Blade takes 5.4 at night (36 → 41.4); blocked: the foe lost the same
   10.8 less by day, 0 more at night: 10.8 less in all · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · Taken, but blocked: the foe lost nothing more. The discovery condition is not met
   ok  taken at night but blocked: the foe lost the same, not a discovery
   ok  what the day lost is still counted (10.8)
STEP 11/13 s_drained
   ok  your stamina shown
   keep: dealt 118.8 · full 24.0 s
   carry: dealt 113.4 · full 24.0 s
     2.6 s · Pendulum Blade gives up 5.4 by day (41.4 → 36); the foe lost 5.4 less
     12.0 s · day again, 5.4 unused: it never struck that night
   5.4 less by day, 0 more at night: 5.4 less in all · Both fights struck at the same moments with the same random draws; night haste +15% unchanged · What was given went unused. The discovery condition is not met
   ok  out of stamina: it never struck that night, lost when the day came again
STEP 12/13 restart
   ok  start over: nothing fought, the receiver and the choice back to the first ones
STEP 13/13 close_window
   ok  back closes the practice
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (48 before, nothing written or added)
REPLAY OK · 13 steps · 0 mismatches
```

