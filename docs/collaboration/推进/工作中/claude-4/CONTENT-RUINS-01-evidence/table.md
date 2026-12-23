# 原始读数（冲阵枪兵与同档敌人）

脚本 [probe.gd.txt](probe.gd.txt)、[kits.gd.txt](kits.gd.txt)，另存为 .gd 后用 `--script` 跑。敌人从作者 JSON 导入到内存。

每行：敌人、档位、木桩段、总胜率、平均秒数、少带件数、抽到的套路；竖线后是各木桩「胜率/赢时余血」。

```
ROW spear_charger t0 s0 win 86% dur 10.6 short 0 builds { "-": 75, "no_armor": 105 } | burst/0/0 100/39, burst/0/1 100/49, burst/0/2 100/100, rapid/0/0 100/19, rapid/0/1 10/0, rapid/0/2 100/86, bleed/0/0 100/40, bleed/0/1 80/11, bleed/0/2 100/25, shield/0/0 90/37, shield/0/1 0/0, shield/0/2 100/25, armor/0/0 90/66, armor/0/1 100/100, armor/0/2 100/84, blade/0/0 100/56, blade/0/1 80/18, blade/0/2 100/49
ROW spear_charger t1 s1 win 87% dur 9.9 short 0 builds { "-": 74, "brace": 64, "three_points": 27, "no_armor": 15 } | burst/1/0 80/25, burst/1/1 60/15, burst/1/2 100/77, rapid/1/0 100/66, rapid/1/1 100/21, rapid/1/2 60/17, bleed/1/0 100/54, bleed/1/1 90/32, bleed/1/2 100/88, shield/1/0 30/19, shield/1/1 100/23, shield/1/2 100/35, armor/1/0 100/91, armor/1/1 100/95, armor/1/2 100/79, blade/1/0 100/10, blade/1/1 100/58, blade/1/2 60/8
ROW marksman t1 s1 win 97% dur 6.7 short 0 builds { "bow_no_arrows": 22, "quiver_full": 82, "-": 76 } | burst/1/0 80/49, burst/1/1 100/31, burst/1/2 100/99, rapid/1/0 100/92, rapid/1/1 100/59, rapid/1/2 90/45, bleed/1/0 100/78, bleed/1/1 100/70, bleed/1/2 100/99, shield/1/0 80/26, shield/1/1 100/50, shield/1/2 100/58, armor/1/0 100/88, armor/1/1 100/97, armor/1/2 100/94, blade/1/0 100/47, blade/1/1 100/76, blade/1/2 100/39
ROW smuggler t1 s1 win 95% dur 7.8 short 0 builds { "-": 73, "quick_hands": 107 } | burst/1/0 70/35, burst/1/1 90/25, burst/1/2 100/96, rapid/1/0 100/85, rapid/1/1 100/77, rapid/1/2 90/34, bleed/1/0 100/97, bleed/1/1 100/76, bleed/1/2 100/97, shield/1/0 100/68, shield/1/1 100/85, shield/1/2 100/94, armor/1/0 100/99, armor/1/1 100/89, armor/1/2 100/92, blade/1/0 80/50, blade/1/1 100/98, blade/1/2 90/28
ROW bruiser t1 s1 win 57% dur 9.3 short 0 builds { "heavy_cure": 67, "all_swing": 35, "-": 78 } | burst/1/0 10/12, burst/1/1 10/8, burst/1/2 100/82, rapid/1/0 70/65, rapid/1/1 60/16, rapid/1/2 40/27, bleed/1/0 90/45, bleed/1/1 90/49, bleed/1/2 100/82, shield/1/0 10/23, shield/1/1 40/20, shield/1/2 10/36, armor/1/0 50/88, armor/1/1 80/69, armor/1/2 60/71, blade/1/0 60/31, blade/1/1 80/45, blade/1/2 80/31
ROW spear_charger t2 s2 win 50% dur 8.5 short 0 builds { "brace": 86, "-": 60, "three_points": 34 } | burst/2/0 0/0, burst/2/1 100/78, burst/2/2 10/15, rapid/2/0 10/5, rapid/2/1 0/0, rapid/2/2 100/29, bleed/2/0 60/10, bleed/2/1 100/100, bleed/2/2 100/88, shield/2/0 0/0, shield/2/1 10/14, shield/2/2 40/30, armor/2/0 100/81, armor/2/1 100/100, armor/2/2 70/43, blade/2/0 10/1, blade/2/1 0/0, blade/2/2 100/71
ROW warden t2 s2 win 68% dur 12.9 short 1 builds { "legionary": 118, "-": 62 } | burst/2/0 0/0, burst/2/1 100/100, burst/2/2 30/19, rapid/2/0 70/26, rapid/2/1 0/0, rapid/2/2 100/47, bleed/2/0 100/64, bleed/2/1 100/100, bleed/2/2 100/71, shield/2/0 70/32, shield/2/1 90/41, shield/2/2 100/78, armor/2/0 100/91, armor/2/1 100/100, armor/2/2 40/20, blade/2/0 0/0, blade/2/1 30/16, blade/2/2 100/93
ROW brute t2 s2 win 35% dur 11.9 short 0 builds { "-": 68, "barbarian_kit": 105, "two_hammers": 7 } | burst/2/0 10/51, burst/2/1 100/74, burst/2/2 10/11, rapid/2/0 10/0, rapid/2/1 0/0, rapid/2/2 60/81, bleed/2/0 30/51, bleed/2/1 100/69, bleed/2/2 90/77, shield/2/0 0/0, shield/2/1 10/12, shield/2/2 20/59, armor/2/0 10/40, armor/2/1 90/99, armor/2/2 0/0, blade/2/0 0/0, blade/2/1 10/63, blade/2/2 80/67
ROW witch_doctor t2 s2 win 63% dur 9.1 short 0 builds { "-": 79, "festering": 34, "venom_kit": 59, "vials_only": 8 } | burst/2/0 30/31, burst/2/1 80/65, burst/2/2 40/43, rapid/2/0 80/54, rapid/2/1 40/38, rapid/2/2 90/63, bleed/2/0 60/73, bleed/2/1 80/75, bleed/2/2 90/81, shield/2/0 50/59, shield/2/1 50/61, shield/2/2 50/81, armor/2/0 80/83, armor/2/1 70/93, armor/2/2 80/66, blade/2/0 50/47, blade/2/1 40/57, blade/2/2 90/86
```

对一个不出手的靶子，每段平均伤害（open 是开战那一刻，另列、不并进 0-3s）：

```
CURVE spear_charger t0 open 17 | 0-3s 34 | 3-6 35 | 6-9 34 | 9+ 70
CURVE spear_charger t1 open 37 | 0-3s 76 | 3-6 61 | 6-9 32 | 9+ 74
CURVE spear_charger t2 open 74 | 0-3s 92 | 3-6 74 | 6-9 45 | 9+ 110
CURVE spear_charger t3 open 73 | 0-3s 95 | 3-6 80 | 6-9 61 | 9+ 132
CURVE smuggler t0 open 0 | 0-3s 42 | 3-6 53 | 6-9 54 | 9+ 65
CURVE smuggler t1 open 0 | 0-3s 52 | 3-6 68 | 6-9 68 | 9+ 78
CURVE smuggler t2 open 0 | 0-3s 99 | 3-6 119 | 6-9 74 | 9+ 63
CURVE smuggler t3 open 1 | 0-3s 200 | 3-6 169 | 6-9 57 | 9+ 74
CURVE bruiser t0 open 0 | 0-3s 41 | 3-6 49 | 6-9 47 | 9+ 82
CURVE bruiser t1 open 5 | 0-3s 63 | 3-6 73 | 6-9 68 | 9+ 102
CURVE bruiser t2 open 18 | 0-3s 110 | 3-6 118 | 6-9 131 | 9+ 159
CURVE bruiser t3 open 55 | 0-3s 230 | 3-6 236 | 6-9 154 | 9+ 192
CURVE warden t0 open 0 | 0-3s 24 | 3-6 37 | 6-9 37 | 9+ 61
CURVE warden t1 open 0 | 0-3s 36 | 3-6 65 | 6-9 65 | 9+ 101
CURVE warden t2 open 0 | 0-3s 49 | 3-6 86 | 6-9 78 | 9+ 90
CURVE warden t3 open 0 | 0-3s 154 | 3-6 167 | 6-9 77 | 9+ 104
```
